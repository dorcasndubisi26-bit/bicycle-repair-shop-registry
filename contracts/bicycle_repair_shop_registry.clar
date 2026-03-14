;; title: bicycle_repair_shop_registry
;; version: 1.0.0
;; summary: Smart contract for Bicycle Repair Shop Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var shop-counter uint u0)

(define-map shops
  { shop-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    location: (string-ascii 200),
    phone: (string-ascii 20),
    rating: uint,
    created-at: uint,
    is-active: bool
  }
)

(define-map shop-reviews
  { shop-id: uint, reviewer: principal }
  {
    rating: uint,
    comment: (string-ascii 500),
    review-date: uint
  }
)

(define-map shop-services
  { shop-id: uint, service-type: (string-ascii 50) }
  {
    price: uint,
    estimated-days: uint
  }
)

(define-read-only (get-shop (shop-id uint))
  (map-get? shops { shop-id: shop-id })
)

(define-read-only (get-shop-service (shop-id uint) (service-type (string-ascii 50)))
  (map-get? shop-services { shop-id: shop-id, service-type: service-type })
)

(define-read-only (get-shop-review (shop-id uint) (reviewer principal))
  (map-get? shop-reviews { shop-id: shop-id, reviewer: reviewer })
)

(define-public (register-shop (name (string-ascii 100)) (location (string-ascii 200)) (phone (string-ascii 20)))
  (let ((new-shop-id (+ (var-get shop-counter) u1)))
    (map-set shops
      { shop-id: new-shop-id }
      {
        owner: tx-sender,
        name: name,
        location: location,
        phone: phone,
        rating: u0,
        created-at: burn-block-height,
        is-active: true
      }
    )
    (var-set shop-counter new-shop-id)
    (ok new-shop-id)
  )
)

(define-public (add-service (shop-id uint) (service-type (string-ascii 50)) (price uint) (estimated-days uint))
  (let ((shop (map-get? shops { shop-id: shop-id })))
    (if (is-none shop)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap-panic shop)) tx-sender))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set shop-services
            { shop-id: shop-id, service-type: service-type }
            { price: price, estimated-days: estimated-days }
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (submit-review (shop-id uint) (rating uint) (comment (string-ascii 500)))
  (let ((shop (map-get? shops { shop-id: shop-id })))
    (if (is-none shop)
      (err ERR-NOT-FOUND)
      (if (or (< rating u1) (> rating u5))
        (err ERR-INVALID-INPUT)
        (begin
          (map-set shop-reviews
            { shop-id: shop-id, reviewer: tx-sender }
            { rating: rating, comment: comment, review-date: burn-block-height }
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (deactivate-shop (shop-id uint))
  (let ((shop (map-get? shops { shop-id: shop-id })))
    (if (is-none shop)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap-panic shop)) tx-sender))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set shops
            { shop-id: shop-id }
            (merge (unwrap-panic shop) { is-active: false })
          )
          (ok true)
        )
      )
    )
  )
)
