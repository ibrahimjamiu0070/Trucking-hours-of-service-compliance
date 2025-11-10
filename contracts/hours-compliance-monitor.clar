;; Trucking Hours of Service Compliance Monitor
;; Tracks driver hours, enforces rest periods, prevents violations,
;; generates compliance reports, and ensures DOT regulatory adherence

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-value (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-hours-exceeded (err u106))
(define-constant err-rest-required (err u107))

;; Duty status codes
(define-constant status-off-duty u0)
(define-constant status-sleeper-berth u1)
(define-constant status-driving u2)
(define-constant status-on-duty-not-driving u3)

;; HOS limits (in minutes for precision)
(define-constant max-driving-daily u660)        ;; 11 hours
(define-constant max-on-duty-daily u840)        ;; 14 hours
(define-constant max-duty-weekly u4200)         ;; 70 hours / 8 days
(define-constant required-rest-period u600)     ;; 10 hours
(define-constant required-break u30)            ;; 30 minutes
(define-constant break-threshold u480)          ;; 8 hours before break required
(define-constant restart-period u2040)          ;; 34 hours

;; Data Variables
(define-data-var driver-count uint u0)
(define-data-var duty-record-count uint u0)
(define-data-var violation-count uint u0)
(define-data-var carrier-count uint u0)

;; Data Maps

;; Driver profiles
(define-map drivers
  { driver-id: principal }
  {
    name: (string-ascii 100),
    cdl-class: uint,
    registered-at: uint,
    carrier-id: uint,
    active: bool,
    current-status: uint,
    status-start-time: uint,
    total-violations: uint,
    last-rest-start: uint,
    last-break-time: uint
  }
)

;; Duty status records
(define-map duty-records
  { record-id: uint }
  {
    driver-id: principal,
    status: uint,
    start-time: uint,
    end-time: (optional uint),
    duration: uint,
    location: (string-ascii 100),
    notes: (string-ascii 200)
  }
)

;; Driver record index
(define-map driver-duty-records
  { driver-id: principal, record-index: uint }
  { record-id: uint }
)

;; Driver record counts
(define-map driver-record-counts
  { driver-id: principal }
  { count: uint }
)

;; Driving periods (for detailed tracking)
(define-map driving-periods
  { period-id: uint }
  {
    driver-id: principal,
    start-time: uint,
    end-time: uint,
    duration: uint,
    distance: uint,
    break-taken: bool
  }
)

;; Rest periods
(define-map rest-periods
  { rest-id: uint }
  {
    driver-id: principal,
    start-time: uint,
    end-time: uint,
    duration: uint,
    rest-type: uint
  }
)

;; Violations
(define-map violations
  { violation-id: uint }
  {
    driver-id: principal,
    violation-type: (string-ascii 50),
    severity: uint,
    detected-at: uint,
    hours-exceeded: uint,
    resolved: bool,
    resolution-notes: (optional (string-ascii 200))
  }
)

;; Motor carriers
(define-map carriers
  { carrier-id: uint }
  {
    name: (string-ascii 100),
    dot-number: uint,
    registered-at: uint,
    active: bool,
    driver-count: uint,
    total-violations: uint
  }
)

;; Hours summary (rolling 8-day window)
(define-map hours-summary
  { driver-id: principal, period-start: uint }
  {
    total-driving: uint,
    total-on-duty: uint,
    total-rest: uint,
    violation-count: uint,
    last-updated: uint
  }
)

;; Driver availability status
(define-map driver-availability
  { driver-id: principal }
  {
    available-driving-hours: uint,
    available-on-duty-hours: uint,
    rest-required: bool,
    break-required: bool,
    next-available-time: uint
  }
)

;; Read-only functions

(define-read-only (get-driver (driver-id principal))
  (map-get? drivers { driver-id: driver-id })
)

(define-read-only (get-duty-record (record-id uint))
  (map-get? duty-records { record-id: record-id })
)

(define-read-only (get-driver-duty-record (driver-id principal) (record-index uint))
  (match (map-get? driver-duty-records { driver-id: driver-id, record-index: record-index })
    entry (map-get? duty-records { record-id: (get record-id entry) })
    none
  )
)

(define-read-only (get-violation (violation-id uint))
  (map-get? violations { violation-id: violation-id })
)

(define-read-only (get-carrier (carrier-id uint))
  (map-get? carriers { carrier-id: carrier-id })
)

(define-read-only (get-hours-summary (driver-id principal) (period-start uint))
  (map-get? hours-summary { driver-id: driver-id, period-start: period-start })
)

(define-read-only (get-driver-availability (driver-id principal))
  (map-get? driver-availability { driver-id: driver-id })
)

(define-read-only (get-driver-count)
  (var-get driver-count)
)

(define-read-only (get-violation-count)
  (var-get violation-count)
)

(define-read-only (get-carrier-count)
  (var-get carrier-count)
)

(define-read-only (is-driver-active (driver-id principal))
  (match (map-get? drivers { driver-id: driver-id })
    driver (get active driver)
    false
  )
)

;; Public functions

;; Register a motor carrier
(define-public (register-carrier (carrier-id uint) (name (string-ascii 100)) (dot-number uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? carriers { carrier-id: carrier-id })) err-already-exists)
    (asserts! (> dot-number u0) err-invalid-value)
    
    (map-set carriers
      { carrier-id: carrier-id }
      {
        name: name,
        dot-number: dot-number,
        registered-at: block-height,
        active: true,
        driver-count: u0,
        total-violations: u0
      }
    )
    (var-set carrier-count (+ (var-get carrier-count) u1))
    (ok true)
  )
)

;; Register a commercial driver
(define-public (register-driver (driver-id principal) (name (string-ascii 100)) (cdl-class uint) (carrier-id uint))
  (let
    (
      (carrier (unwrap! (map-get? carriers { carrier-id: carrier-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? drivers { driver-id: driver-id })) err-already-exists)
    (asserts! (and (>= cdl-class u1) (<= cdl-class u3)) err-invalid-value)
    (asserts! (get active carrier) err-invalid-status)
    
    (map-set drivers
      { driver-id: driver-id }
      {
        name: name,
        cdl-class: cdl-class,
        registered-at: block-height,
        carrier-id: carrier-id,
        active: true,
        current-status: status-off-duty,
        status-start-time: block-height,
        total-violations: u0,
        last-rest-start: block-height,
        last-break-time: block-height
      }
    )
    
    ;; Initialize record count
    (map-set driver-record-counts
      { driver-id: driver-id }
      { count: u0 }
    )
    
    ;; Update carrier driver count
    (map-set carriers
      { carrier-id: carrier-id }
      (merge carrier { driver-count: (+ (get driver-count carrier) u1) })
    )
    
    (var-set driver-count (+ (var-get driver-count) u1))
    (ok true)
  )
)

;; Record duty status change
(define-public (record-duty-status (new-status uint) (location (string-ascii 100)) (notes (string-ascii 200)))
  (let
    (
      (driver (unwrap! (map-get? drivers { driver-id: tx-sender }) err-not-found))
      (record-id (var-get duty-record-count))
      (record-count-entry (unwrap! (map-get? driver-record-counts { driver-id: tx-sender }) err-not-found))
      (record-index (get count record-count-entry))
      (duration (- block-height (get status-start-time driver)))
    )
    (asserts! (get active driver) err-invalid-status)
    (asserts! (<= new-status status-on-duty-not-driving) err-invalid-value)
    
    ;; Close previous duty record
    (if (> record-index u0)
      (let
        (
          (prev-record-entry (unwrap! (map-get? driver-duty-records 
            { driver-id: tx-sender, record-index: (- record-index u1) }) err-not-found))
          (prev-record-id (get record-id prev-record-entry))
          (prev-record (unwrap! (map-get? duty-records { record-id: prev-record-id }) err-not-found))
        )
        (begin
          (map-set duty-records
            { record-id: prev-record-id }
            (merge prev-record {
              end-time: (some block-height),
              duration: duration
            })
          )
          true
        )
      )
      true
    )
    
    ;; Create new duty record
    (map-set duty-records
      { record-id: record-id }
      {
        driver-id: tx-sender,
        status: new-status,
        start-time: block-height,
        end-time: none,
        duration: u0,
        location: location,
        notes: notes
      }
    )
    
    ;; Index record for driver
    (map-set driver-duty-records
      { driver-id: tx-sender, record-index: record-index }
      { record-id: record-id }
    )
    
    ;; Update record count
    (map-set driver-record-counts
      { driver-id: tx-sender }
      { count: (+ record-index u1) }
    )
    
    ;; Update driver status
    (map-set drivers
      { driver-id: tx-sender }
      (merge driver {
        current-status: new-status,
        status-start-time: block-height,
        last-rest-start: (if (or (is-eq new-status status-off-duty) (is-eq new-status status-sleeper-berth))
          block-height
          (get last-rest-start driver)
        )
      })
    )
    
    (var-set duty-record-count (+ record-id u1))
    (ok record-id)
  )
)

;; Record a violation
(define-public (record-violation 
  (driver-id principal) 
  (violation-type (string-ascii 50)) 
  (severity uint) 
  (hours-exceeded uint)
)
  (let
    (
      (driver (unwrap! (map-get? drivers { driver-id: driver-id }) err-not-found))
      (carrier (unwrap! (map-get? carriers { carrier-id: (get carrier-id driver) }) err-not-found))
      (violation-id (var-get violation-count))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= severity u1) (<= severity u3)) err-invalid-value)
    
    (map-set violations
      { violation-id: violation-id }
      {
        driver-id: driver-id,
        violation-type: violation-type,
        severity: severity,
        detected-at: block-height,
        hours-exceeded: hours-exceeded,
        resolved: false,
        resolution-notes: none
      }
    )
    
    ;; Update driver violation count
    (map-set drivers
      { driver-id: driver-id }
      (merge driver { total-violations: (+ (get total-violations driver) u1) })
    )
    
    ;; Update carrier violation count
    (map-set carriers
      { carrier-id: (get carrier-id driver) }
      (merge carrier { total-violations: (+ (get total-violations carrier) u1) })
    )
    
    (var-set violation-count (+ violation-id u1))
    (ok violation-id)
  )
)

;; Resolve a violation
(define-public (resolve-violation (violation-id uint) (resolution-notes (string-ascii 200)))
  (let
    (
      (violation (unwrap! (map-get? violations { violation-id: violation-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get resolved violation)) err-invalid-status)
    
    (map-set violations
      { violation-id: violation-id }
      (merge violation {
        resolved: true,
        resolution-notes: (some resolution-notes)
      })
    )
    (ok true)
  )
)

;; Update hours summary for a driver
(define-public (update-hours-summary 
  (driver-id principal) 
  (period-start uint) 
  (total-driving uint) 
  (total-on-duty uint) 
  (total-rest uint)
  (violation-count-period uint)
)
  (let
    (
      (driver (unwrap! (map-get? drivers { driver-id: driver-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get active driver) err-invalid-status)
    
    (map-set hours-summary
      { driver-id: driver-id, period-start: period-start }
      {
        total-driving: total-driving,
        total-on-duty: total-on-duty,
        total-rest: total-rest,
        violation-count: violation-count-period,
        last-updated: block-height
      }
    )
    (ok true)
  )
)

;; Update driver availability
(define-public (update-driver-availability 
  (driver-id principal) 
  (available-driving uint) 
  (available-on-duty uint)
  (rest-required bool)
  (break-required bool)
  (next-available uint)
)
  (let
    (
      (driver (unwrap! (map-get? drivers { driver-id: driver-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get active driver) err-invalid-status)
    
    (map-set driver-availability
      { driver-id: driver-id }
      {
        available-driving-hours: available-driving,
        available-on-duty-hours: available-on-duty,
        rest-required: rest-required,
        break-required: break-required,
        next-available-time: next-available
      }
    )
    (ok true)
  )
)

;; Update driver status (active/inactive)
(define-public (update-driver-status (driver-id principal) (active bool))
  (let
    (
      (driver (unwrap! (map-get? drivers { driver-id: driver-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set drivers
      { driver-id: driver-id }
      (merge driver { active: active })
    )
    (ok true)
  )
)

;; Update carrier status
(define-public (update-carrier-status (carrier-id uint) (active bool))
  (let
    (
      (carrier (unwrap! (map-get? carriers { carrier-id: carrier-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set carriers
      { carrier-id: carrier-id }
      (merge carrier { active: active })
    )
    (ok true)
  )
)

;; Record rest period
(define-public (record-rest-period 
  (driver-id principal) 
  (start-time uint) 
  (end-time uint) 
  (rest-type uint)
)
  (let
    (
      (driver (unwrap! (map-get? drivers { driver-id: driver-id }) err-not-found))
      (duration (- end-time start-time))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get active driver) err-invalid-status)
    (asserts! (> duration u0) err-invalid-value)
    (asserts! (<= rest-type u1) err-invalid-value)
    
    (map-set rest-periods
      { rest-id: (var-get duty-record-count) }
      {
        driver-id: driver-id,
        start-time: start-time,
        end-time: end-time,
        duration: duration,
        rest-type: rest-type
      }
    )
    (ok true)
  )
)

;; Get driver record count
(define-read-only (get-driver-record-count (driver-id principal))
  (match (map-get? driver-record-counts { driver-id: driver-id })
    entry (ok (get count entry))
    err-not-found
  )
)

;; Check if driver needs rest
(define-read-only (needs-rest (driver-id principal))
  (match (map-get? drivers { driver-id: driver-id })
    driver
      (let
        (
          (time-since-rest (- block-height (get last-rest-start driver)))
        )
        (ok (>= time-since-rest required-rest-period))
      )
    err-not-found
  )
)

