;; title: custom_embroidery_service_registry
;; version: 1.0.0
;; summary: Smart contract for Custom Embroidery Service Registry

;; Error constants
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-SERVICE-EXISTS u409)
(define-constant ERR-INSUFFICIENT-BALANCE u402)

;; Data structures
(define-map services
  { service-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    description: (string-ascii 256),
    hourly-rate: uint,
    created-at: uint,
    active: bool
  }
)

(define-map service-reviews
  { service-id: uint, reviewer: principal }
  {
    rating: uint,
    comment: (string-ascii 256),
    timestamp: uint
  }
)

(define-map service-requests
  { request-id: uint }
  {
    service-id: uint,
    client: principal,
    status: (string-ascii 20),
    hours-requested: uint,
    created-at: uint
  }
)

;; State variables
(define-data-var next-service-id uint u1)
(define-data-var next-request-id uint u1)
(define-data-var total-services uint u0)

;; Register a new embroidery service
(define-public (register-service (name (string-ascii 100)) (description (string-ascii 256)) (hourly-rate uint))
  (let ((service-id (var-get next-service-id)))
    (if (> hourly-rate u0)
      (begin
        (map-set services
          { service-id: service-id }
          {
            owner: tx-sender,
            name: name,
            description: description,
            hourly-rate: hourly-rate,
            created-at: burn-block-height,
            active: true
          }
        )
        (var-set next-service-id (+ service-id u1))
        (var-set total-services (+ (var-get total-services) u1))
        (ok service-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

;; Update service details
(define-public (update-service (service-id uint) (name (string-ascii 100)) (hourly-rate uint))
  (let ((service (map-get? services { service-id: service-id })))
    (match service
      service-data
        (if (is-eq (get owner service-data) tx-sender)
          (begin
            (map-set services
              { service-id: service-id }
              (merge service-data { name: name, hourly-rate: hourly-rate })
            )
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

;; Request embroidery service
(define-public (request-service (service-id uint) (hours uint))
  (let ((request-id (var-get next-request-id))
        (service (map-get? services { service-id: service-id })))
    (match service
      service-data
        (begin
          (map-set service-requests
            { request-id: request-id }
            {
              service-id: service-id,
              client: tx-sender,
              status: "pending",
              hours-requested: hours,
              created-at: burn-block-height
            }
          )
          (var-set next-request-id (+ request-id u1))
          (ok request-id)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

;; Submit review for service
(define-public (review-service (service-id uint) (rating uint) (comment (string-ascii 256)))
  (if (and (>= rating u1) (<= rating u5))
    (begin
      (map-set service-reviews
        { service-id: service-id, reviewer: tx-sender }
        {
          rating: rating,
          comment: comment,
          timestamp: burn-block-height
        }
      )
      (ok true)
    )
    (err ERR-INVALID-INPUT)
  )
)

;; Deactivate service
(define-public (deactivate-service (service-id uint))
  (let ((service (map-get? services { service-id: service-id })))
    (match service
      service-data
        (if (is-eq (get owner service-data) tx-sender)
          (begin
            (map-set services
              { service-id: service-id }
              (merge service-data { active: false })
            )
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

;; Get service details
(define-read-only (get-service (service-id uint))
  (map-get? services { service-id: service-id })
)

;; Get service review
(define-read-only (get-service-review (service-id uint) (reviewer principal))
  (map-get? service-reviews { service-id: service-id, reviewer: reviewer })
)

;; Get request details
(define-read-only (get-service-request (request-id uint))
  (map-get? service-requests { request-id: request-id })
)
