;; Craft Registry Contract
;; Manages craft registration, metadata, and ownership

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u401))
(define-constant ERR_CRAFT_NOT_FOUND (err u404))
(define-constant ERR_ARTISAN_NOT_FOUND (err u405))
(define-constant ERR_ALREADY_EXISTS (err u409))
(define-constant ERR_INVALID_INPUT (err u400))
(define-constant ERR_NOT_OWNER (err u403))

;; Data Variables
(define-data-var next-craft-id uint u1)
(define-data-var next-artisan-id uint u1)

;; Data Maps
(define-map artisans
  { artisan-id: uint }
  {
    owner: principal,
    name: (string-utf8 100),
    workshop-location: (string-utf8 200),
    specialties: (list 10 (string-ascii 50)),
    verified: bool,
    reputation-score: uint,
    total-crafts: uint,
    created-at: uint,
    is-active: bool
  }
)

(define-map artisan-by-owner
  { owner: principal }
  { artisan-id: uint }
)

(define-map crafts
  { craft-id: uint }
  {
    artisan-id: uint,
    owner: principal,
    name: (string-utf8 100),
    description: (string-utf8 500),
    craft-type: (string-ascii 50),
    materials: (list 20 (string-ascii 30)),
    creation-date: uint,
    price: uint,
    image-hash: (string-ascii 64),
    is-for-sale: bool,
    is-certified: bool,
    created-at: uint
  }
)

(define-map craft-ownership-history
  { craft-id: uint }
  {
    previous-owners: (list 50 principal),
    transfer-dates: (list 50 uint),
    transfer-count: uint
  }
)

(define-map artisan-crafts
  { artisan-id: uint }
  {
    craft-ids: (list 100 uint),
    total-sales: uint,
    total-earnings: uint
  }
)

;; Private Functions
(define-private (is-valid-string (str (string-utf8 500)))
  (> (len str) u0)
)

(define-private (add-craft-to-artisan (artisan-id uint) (craft-id uint))
  (let 
    (
      (current-crafts (default-to 
        { craft-ids: (list), total-sales: u0, total-earnings: u0 }
        (map-get? artisan-crafts { artisan-id: artisan-id })
      ))
    )
    (map-set artisan-crafts { artisan-id: artisan-id }
      (merge current-crafts
        {
          craft-ids: (unwrap! (as-max-len? (append (get craft-ids current-crafts) craft-id) u100) (err u999))
        }
      )
    )
    (ok true)
  )
)

;; Public Functions

;; Register new artisan
(define-public (register-artisan 
  (name (string-utf8 100))
  (workshop-location (string-utf8 200))
  (specialties (list 10 (string-ascii 50)))
)
  (let 
    (
      (artisan-id (var-get next-artisan-id))
      (owner tx-sender)
    )
    (asserts! (is-valid-string name) ERR_INVALID_INPUT)
    (asserts! (is-none (map-get? artisan-by-owner { owner: owner })) ERR_ALREADY_EXISTS)
    
    (map-set artisans { artisan-id: artisan-id }
      {
        owner: owner,
        name: name,
        workshop-location: workshop-location,
        specialties: specialties,
        verified: false,
        reputation-score: u100,
        total-crafts: u0,
        created-at: block-height,
        is-active: true
      }
    )
    
    (map-set artisan-by-owner { owner: owner } { artisan-id: artisan-id })
    (var-set next-artisan-id (+ artisan-id u1))
    (ok artisan-id)
  )
)

;; Register new craft
(define-public (register-craft 
  (name (string-utf8 100))
  (description (string-utf8 500))
  (craft-type (string-ascii 50))
  (materials (list 20 (string-ascii 30)))
  (creation-date uint)
  (price uint)
  (image-hash (string-ascii 64))
)
  (let 
    (
      (craft-id (var-get next-craft-id))
      (owner tx-sender)
      (artisan-data (unwrap! (map-get? artisan-by-owner { owner: owner }) ERR_ARTISAN_NOT_FOUND))
      (artisan-id (get artisan-id artisan-data))
    )
    (asserts! (is-valid-string name) ERR_INVALID_INPUT)
    (asserts! (> price u0) ERR_INVALID_INPUT)
    
    (map-set crafts { craft-id: craft-id }
      {
        artisan-id: artisan-id,
        owner: owner,
        name: name,
        description: description,
        craft-type: craft-type,
        materials: materials,
        creation-date: creation-date,
        price: price,
        image-hash: image-hash,
        is-for-sale: false,
        is-certified: false,
        created-at: block-height
      }
    )
    
    ;; Update artisan's craft count
    (let 
      (
        (current-artisan (unwrap! (map-get? artisans { artisan-id: artisan-id }) ERR_ARTISAN_NOT_FOUND))
      )
      (map-set artisans { artisan-id: artisan-id }
        (merge current-artisan
          {
            total-crafts: (+ (get total-crafts current-artisan) u1)
          }
        )
      )
    )
    
    ;; Initialize ownership history
    (map-set craft-ownership-history { craft-id: craft-id }
      {
        previous-owners: (list),
        transfer-dates: (list),
        transfer-count: u0
      }
    )
    
    ;; Add craft to artisan's collection
    (try! (add-craft-to-artisan artisan-id craft-id))
    
    (var-set next-craft-id (+ craft-id u1))
    (ok craft-id)
  )
)

;; Transfer craft ownership
(define-public (transfer-craft (craft-id uint) (new-owner principal))
  (let 
    (
      (craft-data (unwrap! (map-get? crafts { craft-id: craft-id }) ERR_CRAFT_NOT_FOUND))
      (current-owner (get owner craft-data))
      (current-history (default-to 
        { previous-owners: (list), transfer-dates: (list), transfer-count: u0 }
        (map-get? craft-ownership-history { craft-id: craft-id })
      ))
    )
    (asserts! (is-eq tx-sender current-owner) ERR_NOT_OWNER)
    (asserts! (not (is-eq current-owner new-owner)) ERR_INVALID_INPUT)
    
    ;; Update craft ownership
    (map-set crafts { craft-id: craft-id }
      (merge craft-data
        {
          owner: new-owner,
          is-for-sale: false
        }
      )
    )
    
    ;; Update ownership history
    (map-set craft-ownership-history { craft-id: craft-id }
      {
        previous-owners: (unwrap! (as-max-len? (append (get previous-owners current-history) current-owner) u50) (err u999)),
        transfer-dates: (unwrap! (as-max-len? (append (get transfer-dates current-history) block-height) u50) (err u999)),
        transfer-count: (+ (get transfer-count current-history) u1)
      }
    )
    
    (ok true)
  )
)

;; Set craft for sale
(define-public (set-craft-for-sale (craft-id uint) (for-sale bool))
  (let 
    (
      (craft-data (unwrap! (map-get? crafts { craft-id: craft-id }) ERR_CRAFT_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get owner craft-data)) ERR_NOT_OWNER)
    
    (map-set crafts { craft-id: craft-id }
      (merge craft-data { is-for-sale: for-sale })
    )
    (ok true)
  )
)

;; Update craft price
(define-public (update-craft-price (craft-id uint) (new-price uint))
  (let 
    (
      (craft-data (unwrap! (map-get? crafts { craft-id: craft-id }) ERR_CRAFT_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get owner craft-data)) ERR_NOT_OWNER)
    (asserts! (> new-price u0) ERR_INVALID_INPUT)
    
    (map-set crafts { craft-id: craft-id }
      (merge craft-data { price: new-price })
    )
    (ok true)
  )
)

;; Verify artisan (only contract owner)
(define-public (verify-artisan (artisan-id uint))
  (let 
    (
      (artisan-data (unwrap! (map-get? artisans { artisan-id: artisan-id }) ERR_ARTISAN_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    
    (map-set artisans { artisan-id: artisan-id }
      (merge artisan-data { verified: true })
    )
    (ok true)
  )
)

;; Update artisan reputation
(define-public (update-reputation (artisan-id uint) (new-score uint))
  (let 
    (
      (artisan-data (unwrap! (map-get? artisans { artisan-id: artisan-id }) ERR_ARTISAN_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (<= new-score u1000) ERR_INVALID_INPUT)
    
    (map-set artisans { artisan-id: artisan-id }
      (merge artisan-data { reputation-score: new-score })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get artisan info
(define-read-only (get-artisan (artisan-id uint))
  (map-get? artisans { artisan-id: artisan-id })
)

;; Get artisan by owner
(define-read-only (get-artisan-by-owner (owner principal))
  (map-get? artisan-by-owner { owner: owner })
)

;; Get craft info
(define-read-only (get-craft (craft-id uint))
  (map-get? crafts { craft-id: craft-id })
)

;; Get craft ownership history
(define-read-only (get-craft-history (craft-id uint))
  (map-get? craft-ownership-history { craft-id: craft-id })
)

;; Get artisan's crafts
(define-read-only (get-artisan-crafts (artisan-id uint))
  (map-get? artisan-crafts { artisan-id: artisan-id })
)

;; Get next craft ID
(define-read-only (get-next-craft-id)
  (var-get next-craft-id)
)

;; Get next artisan ID
(define-read-only (get-next-artisan-id)
  (var-get next-artisan-id)
)

;; Check if craft is for sale
(define-read-only (is-craft-for-sale (craft-id uint))
  (match (map-get? crafts { craft-id: craft-id })
    craft-data (get is-for-sale craft-data)
    false
  )
)

;; Check if artisan is verified
(define-read-only (is-artisan-verified (artisan-id uint))
  (match (map-get? artisans { artisan-id: artisan-id })
    artisan-data (get verified artisan-data)
    false
  )
)

