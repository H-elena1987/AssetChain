;; asset-chain.clar
;; A contract for creating a tamper-proof registry of public assets using NFTs.
;; Each asset is represented as a unique NFT, tracking its ownership and status.

;; --- SIP-009 NFT Trait ---
(define-trait nft-trait
  ((get-last-token-id () (response uint uint))
   (get-token-uri (uint) (response (optional (string-ascii 256)) uint))
   (get-owner (uint) (response (optional principal) uint))
   (transfer (uint principal principal) (response bool uint))))

;; --- Constants and Data Structures ---

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-ASSET-NOT-FOUND (err u301))
(define-constant ERR-METADATA-LOCKED (err u302))
(define-constant ERR-INVALID-STATUS (err u303))
(define-constant ERR-INVALID-INPUT (err u304))

(define-non-fungible-token public-asset uint)

(define-map asset-metadata uint {
  asset-type: (string-ascii 50),
  description: (string-utf8 512),
  registration-date: uint,
  status: (string-ascii 20), ;; "active", "decommissioned"
  metadata-locked: bool
})

(define-data-var last-token-id uint u0)
(define-data-var contract-uri (string-ascii 256) "https://example.com/asset-chain.json")

;; --- Validation Functions ---

(define-private (is-valid-status (status (string-ascii 20)))
  (or (is-eq status "active") (is-eq status "decommissioned")))

(define-private (is-valid-asset-type (asset-type (string-ascii 50)))
  (and (> (len asset-type) u0) (<= (len asset-type) u50)))

(define-private (is-valid-uri (uri (string-ascii 256)))
  (and (> (len uri) u0) (<= (len uri) u256)))

(define-private (is-valid-description (description (string-utf8 512)))
  (and (> (len description) u0) (<= (len description) u512)))

(define-private (is-valid-principal (principal-to-check principal))
  (not (is-eq principal-to-check 'SP000000000000000000002Q6VF78)))

;; --- Admin Functions ---

(define-public (set-contract-uri (new-uri (string-ascii 256)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-uri new-uri) ERR-INVALID-INPUT)
    (var-set contract-uri new-uri)
    (ok true)))

;; --- NFT Core Functions ---

(define-read-only (get-last-token-id)
  (ok (var-get last-token-id)))

(define-read-only (get-token-uri (token-id uint))
  (if (is-some (nft-get-owner? public-asset token-id))
    (ok (some (var-get contract-uri)))
    (ok none)))

(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? public-asset token-id)))

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (nft-get-owner? public-asset token-id)) ERR-ASSET-NOT-FOUND)
    (asserts! (is-valid-principal recipient) ERR-INVALID-INPUT)
    (try! (nft-transfer? public-asset token-id sender recipient))
    (ok true)))

;; --- Asset Management Functions ---

;; @desc Mints a new asset NFT and assigns it to a public agency
;; @param recipient: The principal of the agency receiving the asset
;; @param asset-type: The type of asset (e.g., "Vehicle", "Land")
;; @param description: A description of the asset
;; @param initial-status: The initial status of the asset
(define-public (mint-asset (recipient principal) (asset-type (string-ascii 50)) (description (string-utf8 512)) (initial-status (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-asset-type asset-type) ERR-INVALID-INPUT)
    (asserts! (is-valid-description description) ERR-INVALID-INPUT)
    (asserts! (is-valid-status initial-status) ERR-INVALID-STATUS)
    (asserts! (is-valid-principal recipient) ERR-INVALID-INPUT)
    (let ((token-id (+ u1 (var-get last-token-id)))
          (current-block-height block-height))
      (try! (nft-mint? public-asset token-id recipient))
      (map-set asset-metadata token-id {
        asset-type: asset-type,
        description: description,
        registration-date: current-block-height,
        status: initial-status,
        metadata-locked: false
      })
      (var-set last-token-id token-id)
      (ok token-id))))

;; @desc Updates the metadata of an asset
;; @param token-id: The ID of the asset's NFT
;; @param new-description: The new description for the asset
;; @param new-status: The new status of the asset
(define-public (update-asset-metadata (token-id uint) (new-description (string-utf8 512)) (new-status (string-ascii 20)))
  (let ((owner (unwrap! (nft-get-owner? public-asset token-id) ERR-ASSET-NOT-FOUND)))
    (asserts! (is-eq tx-sender owner) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-description new-description) ERR-INVALID-INPUT)
    (asserts! (is-valid-status new-status) ERR-INVALID-STATUS)
    (let ((metadata (unwrap! (map-get? asset-metadata token-id) ERR-ASSET-NOT-FOUND)))
      (asserts! (not (get metadata-locked metadata)) ERR-METADATA-LOCKED)
      (map-set asset-metadata token-id
        (merge metadata {
          description: new-description,
          status: new-status
        }))
      (ok true))))

;; @desc Locks the metadata of an asset to prevent further changes
;; @param token-id: The ID of the asset's NFT
(define-public (lock-asset-metadata (token-id uint))
  (let ((owner (unwrap! (nft-get-owner? public-asset token-id) ERR-ASSET-NOT-FOUND)))
    (asserts! (is-eq tx-sender owner) ERR-NOT-AUTHORIZED)
    (let ((metadata (unwrap! (map-get? asset-metadata token-id) ERR-ASSET-NOT-FOUND)))
      (map-set asset-metadata token-id (merge metadata { metadata-locked: true }))
      (ok true))))

;; --- Read-Only Functions ---

;; @desc Retrieves the metadata for a specific asset
;; @param token-id: The ID of the asset's NFT
(define-read-only (get-asset-metadata (token-id uint))
  (map-get? asset-metadata token-id))

;; @desc Gets the current contract URI
(define-read-only (get-contract-uri)
  (var-get contract-uri))

;; @desc Checks if an asset exists
;; @param token-id: The ID of the asset's NFT
(define-read-only (asset-exists (token-id uint))
  (is-some (nft-get-owner? public-asset token-id)))

;; @desc Gets asset count
(define-read-only (get-asset-count)
  (var-get last-token-id))