;; title: bus_driver_training_registry
;; version: 1.0.0
;; summary: Smart contract for Bus Driver Training Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-STATUS u400)
(define-constant CONTRACT-OWNER tx-sender)

(define-data-var total-drivers uint u0)
(define-data-var registry-active bool true)

(define-map drivers
  { driver-id: uint }
  {
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    status: (string-ascii 20),
    training-completion-date: uint,
    certification-expiry: uint,
    registered-at: uint
  }
)

(define-map training-courses
  { course-id: uint }
  {
    course-name: (string-ascii 100),
    duration-hours: uint,
    instructor: (string-ascii 100),
    created-at: uint
  }
)

(define-map driver-certifications
  { driver-id: uint }
  {
    course-id: uint,
    completion-date: uint,
    score: uint
  }
)

(define-public (register-driver (name (string-ascii 100)) (license-number (string-ascii 50)))
  (let ((driver-id (+ (var-get total-drivers) u1)))
    (if (not (var-get registry-active))
      (err ERR-UNAUTHORIZED)
      (begin
        (map-set drivers
          { driver-id: driver-id }
          {
            name: name,
            license-number: license-number,
            status: "pending",
            training-completion-date: u0,
            certification-expiry: u0,
            registered-at: burn-block-height
          }
        )
        (var-set total-drivers driver-id)
        (ok driver-id)
      )
    )
  )
)

(define-public (complete-training (driver-id uint) (course-id uint) (score uint))
  (let ((driver (map-get? drivers { driver-id: driver-id })))
    (if (is-none driver)
      (err ERR-NOT-FOUND)
      (begin
        (map-set driver-certifications
          { driver-id: driver-id }
          {
            course-id: course-id,
            completion-date: burn-block-height,
            score: score
          }
        )
        (map-set drivers
          { driver-id: driver-id }
          (merge (unwrap-panic driver) { status: "certified", training-completion-date: burn-block-height, certification-expiry: (+ burn-block-height u157680000) })
        )
        (ok true)
      )
    )
  )
)

(define-public (create-training-course (course-name (string-ascii 100)) (duration-hours uint) (instructor (string-ascii 100)))
  (let ((course-id (+ (var-get total-drivers) u1000)))
    (map-set training-courses
      { course-id: course-id }
      {
        course-name: course-name,
        duration-hours: duration-hours,
        instructor: instructor,
        created-at: burn-block-height
      }
    )
    (ok course-id)
  )
)

(define-public (revoke-certification (driver-id uint))
  (let ((driver (map-get? drivers { driver-id: driver-id })))
    (if (is-none driver)
      (err ERR-NOT-FOUND)
      (begin
        (map-set drivers
          { driver-id: driver-id }
          (merge (unwrap-panic driver) { status: "revoked" })
        )
        (ok true)
      )
    )
  )
)

(define-public (toggle-registry (active bool))
  (if (is-eq tx-sender CONTRACT-OWNER)
    (begin
      (var-set registry-active active)
      (ok true)
    )
    (err ERR-UNAUTHORIZED)
  )
)

(define-read-only (get-driver (driver-id uint))
  (map-get? drivers { driver-id: driver-id })
)

(define-read-only (get-driver-certification (driver-id uint))
  (map-get? driver-certifications { driver-id: driver-id })
)

(define-read-only (get-training-course (course-id uint))
  (map-get? training-courses { course-id: course-id })
)
