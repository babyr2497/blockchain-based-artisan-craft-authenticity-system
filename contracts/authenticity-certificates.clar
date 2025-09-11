;; Authenticity Certificates Contract
;; Handles certificate issuance, verification, and management

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u401))
(define-constant ERR_CERTIFICATE_NOT_FOUND (err u404))
(define-constant ERR_ALREADY_CERTIFIED (err u409))
(define-constant ERR_INVALID_INPUT (err u400))
(define-constant ERR_CERTIFICATE_REVOKED (err u410))
(define-constant ERR_NOT_CERTIFIER (err u403))
(define-constant ERR_CRAFT_NOT_FOUND (err u405))

;; Certificate status constants
(define-constant STATUS_ACTIVE u1)
(define-constant STATUS_REVOKED u2)
(define-constant STATUS_EXPIRED u3)

;; Data Variables
(define-data-var next-certificate-id uint u1)
(define-data-var next-certifier-id uint u1)

;; Data Maps
(define-map certified-bodies
  { certifier-id: uint }
  {
    owner: principal,
    name: (string-utf8 100),
    specialization: (string-ascii 50),
    accreditation-info: (string-utf8 300),
    is-authorized: bool,
    certificates-issued: uint,
    created-at: uint
  }
)

(define-map certifier-by-owner
  { owner: principal }
  { certifier-id: uint }
)

(define-map certificates
  { certificate-id: uint }
  {
    craft-id: uint,
    certifier-id: uint,
    craft-owner: principal,
    certificate-type: (string-ascii 50),
    authenticity-score: uint,
    verification-date: uint,
    expiry-date: uint,
    certificate-hash: (string-ascii 64),
    metadata: (string-utf8 500),
    status: uint,
    created-at: uint,
    last-updated: uint
  }
)

(define-map craft-certificates
  { craft-id: uint }
  {
    certificate-ids: (list 10 uint),
    is-certified: bool,
    highest-score: uint,
    latest-certificate: uint
  }
)

(define-map certificate-verification-log
  { certificate-id: uint }
  {
    verification-count: uint,
    last-verified-by: (optional principal),
    last-verification-date: (optional uint),
    verification-history: (list 50 principal)
  }
)

(define-map certifier-performance
  { certifier-id: uint }
  {
    total-issued: uint,
    total-revoked: uint,
    average-score: uint,
    reputation: uint
  }
)

;; Private Functions
(define-private (is-valid-score (score uint))
  (and (>= score u1) (<= score u100))
)

(define-private (is-certificate-active (cert-data {craft-id: uint, certifier-id: uint, craft-owner: principal, certificate-type: (string-ascii 50), authenticity-score: uint, verification-date: uint, expiry-date: uint, certificate-hash: (string-ascii 64), metadata: (string-utf8 500), status: uint, created-at: uint, last-updated: uint}))
  (and 
    (is-eq (get status cert-data) STATUS_ACTIVE)
    (> (get expiry-date cert-data) block-height)
  )
)

(define-private (add-certificate-to-craft (craft-id uint) (certificate-id uint) (score uint))
  (let 
    (
      (current-certs (default-to 
        { certificate-ids: (list), is-certified: false, highest-score: u0, latest-certificate: u0 }
        (map-get? craft-certificates { craft-id: craft-id })
      ))
      (new-highest (if (> score (get highest-score current-certs)) score (get highest-score current-certs)))
    )
    (map-set craft-certificates { craft-id: craft-id }
      {
        certificate-ids: (unwrap! (as-max-len? (append (get certificate-ids current-certs) certificate-id) u10) (err u999)),
        is-certified: true,
        highest-score: new-highest,
        latest-certificate: certificate-id
      }
    )
    (ok true)
  )
)

;; Public Functions

;; Register certification body
(define-public (register-certifier
  (name (string-utf8 100))
  (specialization (string-ascii 50))
  (accreditation-info (string-utf8 300))
)
  (let 
    (
      (certifier-id (var-get next-certifier-id))
      (owner tx-sender)
    )
    (asserts! (> (len name) u0) ERR_INVALID_INPUT)
    (asserts! (is-none (map-get? certifier-by-owner { owner: owner })) ERR_ALREADY_CERTIFIED)
    
    (map-set certified-bodies { certifier-id: certifier-id }
      {
        owner: owner,
        name: name,
        specialization: specialization,
        accreditation-info: accreditation-info,
        is-authorized: false,
        certificates-issued: u0,
        created-at: block-height
      }
    )
    
    (map-set certifier-by-owner { owner: owner } { certifier-id: certifier-id })
    (var-set next-certifier-id (+ certifier-id u1))
    (ok certifier-id)
  )
)

;; Issue authenticity certificate
(define-public (issue-certificate
  (craft-id uint)
  (craft-owner principal)
  (certificate-type (string-ascii 50))
  (authenticity-score uint)
  (expiry-date uint)
  (certificate-hash (string-ascii 64))
  (metadata (string-utf8 500))
)
  (let 
    (
      (certificate-id (var-get next-certificate-id))
      (certifier-data (unwrap! (map-get? certifier-by-owner { owner: tx-sender }) ERR_NOT_CERTIFIER))
      (certifier-id (get certifier-id certifier-data))
      (certifier-info (unwrap! (map-get? certified-bodies { certifier-id: certifier-id }) ERR_NOT_CERTIFIER))
    )
    (asserts! (get is-authorized certifier-info) ERR_NOT_AUTHORIZED)
    (asserts! (is-valid-score authenticity-score) ERR_INVALID_INPUT)
    (asserts! (> expiry-date block-height) ERR_INVALID_INPUT)
    
    ;; Create certificate
    (map-set certificates { certificate-id: certificate-id }
      {
        craft-id: craft-id,
        certifier-id: certifier-id,
        craft-owner: craft-owner,
        certificate-type: certificate-type,
        authenticity-score: authenticity-score,
        verification-date: block-height,
        expiry-date: expiry-date,
        certificate-hash: certificate-hash,
        metadata: metadata,
        status: STATUS_ACTIVE,
        created-at: block-height,
        last-updated: block-height
      }
    )
    
    ;; Initialize verification log
    (map-set certificate-verification-log { certificate-id: certificate-id }
      {
        verification-count: u0,
        last-verified-by: none,
        last-verification-date: none,
        verification-history: (list)
      }
    )
    
    ;; Update craft certification status
    (try! (add-certificate-to-craft craft-id certificate-id authenticity-score))
    
    ;; Update certifier statistics
    (let 
      (
        (current-performance (default-to 
          { total-issued: u0, total-revoked: u0, average-score: u0, reputation: u100 }
          (map-get? certifier-performance { certifier-id: certifier-id })
        ))
        (new-total (+ (get total-issued current-performance) u1))
        (new-avg (/ (+ (* (get average-score current-performance) (get total-issued current-performance)) authenticity-score) new-total))
      )
      (map-set certifier-performance { certifier-id: certifier-id }
        (merge current-performance
          {
            total-issued: new-total,
            average-score: new-avg
          }
        )
      )
    )
    
    ;; Update certifier issued count
    (map-set certified-bodies { certifier-id: certifier-id }
      (merge certifier-info
        {
          certificates-issued: (+ (get certificates-issued certifier-info) u1)
        }
      )
    )
    
    (var-set next-certificate-id (+ certificate-id u1))
    (ok certificate-id)
  )
)

;; Verify certificate authenticity
(define-public (verify-certificate (certificate-id uint))
  (let 
    (
      (cert-data (unwrap! (map-get? certificates { certificate-id: certificate-id }) ERR_CERTIFICATE_NOT_FOUND))
      (current-log (default-to 
        { verification-count: u0, last-verified-by: none, last-verification-date: none, verification-history: (list) }
        (map-get? certificate-verification-log { certificate-id: certificate-id })
      ))
    )
    (asserts! (is-certificate-active cert-data) ERR_CERTIFICATE_REVOKED)
    
    ;; Update verification log
    (map-set certificate-verification-log { certificate-id: certificate-id }
      {
        verification-count: (+ (get verification-count current-log) u1),
        last-verified-by: (some tx-sender),
        last-verification-date: (some block-height),
        verification-history: (unwrap! (as-max-len? (append (get verification-history current-log) tx-sender) u50) (err u999))
      }
    )
    
    (ok {
      is-valid: true,
      authenticity-score: (get authenticity-score cert-data),
      expiry-date: (get expiry-date cert-data),
      certifier-id: (get certifier-id cert-data)
    })
  )
)

;; Revoke certificate (only by issuing certifier or contract owner)
(define-public (revoke-certificate (certificate-id uint))
  (let 
    (
      (cert-data (unwrap! (map-get? certificates { certificate-id: certificate-id }) ERR_CERTIFICATE_NOT_FOUND))
      (certifier-data (map-get? certifier-by-owner { owner: tx-sender }))
    )
    (asserts! (or 
      (is-eq tx-sender CONTRACT_OWNER)
      (match certifier-data
        data (is-eq (get certifier-id data) (get certifier-id cert-data))
        false
      )
    ) ERR_NOT_AUTHORIZED)
    
    (map-set certificates { certificate-id: certificate-id }
      (merge cert-data
        {
          status: STATUS_REVOKED,
          last-updated: block-height
        }
      )
    )
    
    ;; Update certifier revoked count
    (match certifier-data
      data (let 
        (
          (performance (default-to 
            { total-issued: u0, total-revoked: u0, average-score: u0, reputation: u100 }
            (map-get? certifier-performance { certifier-id: (get certifier-id data) })
          ))
        )
        (map-set certifier-performance { certifier-id: (get certifier-id data) }
          (merge performance
            {
              total-revoked: (+ (get total-revoked performance) u1),
              reputation: (if (>= (get reputation performance) u5) (- (get reputation performance) u5) u0)
            }
          )
        )
      )
      true
    )
    
    (ok true)
  )
)

;; Authorize certification body (only contract owner)
(define-public (authorize-certifier (certifier-id uint))
  (let 
    (
      (certifier-data (unwrap! (map-get? certified-bodies { certifier-id: certifier-id }) ERR_NOT_CERTIFIER))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    
    (map-set certified-bodies { certifier-id: certifier-id }
      (merge certifier-data { is-authorized: true })
    )
    (ok true)
  )
)

;; Update certificate metadata
(define-public (update-certificate-metadata (certificate-id uint) (new-metadata (string-utf8 500)))
  (let 
    (
      (cert-data (unwrap! (map-get? certificates { certificate-id: certificate-id }) ERR_CERTIFICATE_NOT_FOUND))
      (certifier-data (unwrap! (map-get? certifier-by-owner { owner: tx-sender }) ERR_NOT_CERTIFIER))
    )
    (asserts! (is-eq (get certifier-id certifier-data) (get certifier-id cert-data)) ERR_NOT_AUTHORIZED)
    
    (map-set certificates { certificate-id: certificate-id }
      (merge cert-data
        {
          metadata: new-metadata,
          last-updated: block-height
        }
      )
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get certificate info
(define-read-only (get-certificate (certificate-id uint))
  (map-get? certificates { certificate-id: certificate-id })
)

;; Get certifier info
(define-read-only (get-certifier (certifier-id uint))
  (map-get? certified-bodies { certifier-id: certifier-id })
)

;; Get certifier by owner
(define-read-only (get-certifier-by-owner (owner principal))
  (map-get? certifier-by-owner { owner: owner })
)

;; Get craft certificates
(define-read-only (get-craft-certificates (craft-id uint))
  (map-get? craft-certificates { craft-id: craft-id })
)

;; Get certificate verification log
(define-read-only (get-verification-log (certificate-id uint))
  (map-get? certificate-verification-log { certificate-id: certificate-id })
)

;; Get certifier performance
(define-read-only (get-certifier-performance (certifier-id uint))
  (map-get? certifier-performance { certifier-id: certifier-id })
)

;; Check if certificate is valid
(define-read-only (is-certificate-valid (certificate-id uint))
  (match (map-get? certificates { certificate-id: certificate-id })
    cert-data (is-certificate-active cert-data)
    false
  )
)

;; Check if craft is certified
(define-read-only (is-craft-certified (craft-id uint))
  (match (map-get? craft-certificates { craft-id: craft-id })
    cert-data (get is-certified cert-data)
    false
  )
)

;; Get next certificate ID
(define-read-only (get-next-certificate-id)
  (var-get next-certificate-id)
)

;; Get next certifier ID
(define-read-only (get-next-certifier-id)
  (var-get next-certifier-id)
)

