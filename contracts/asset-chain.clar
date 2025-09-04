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

;; --- Admin Functions ---

(define-public (set-contract-uri (new-uri (string-ascii 256)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-uri new-uri)
    (ok true)))

;; --- NFT Core Functions ---

(define-read-only (get-last-token-id)
  (ok (var-get last-token-id)))

(define-read-only (get-token-uri (token-id uint))
  (ok (some "https://example.com/asset/{id}.json")))

(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? public-asset token-id)))

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (nft-get-owner? public-asset token-id)) ERR-ASSET-NOT-FOUND)
    (trnsfr token-id sender recipient)))

(define-private (trnsfr (token-id uint) (sender principal) (recipient principal))
  (match (nft-transfer? public-asset token-id sender recipient)
    response (ok response)
    error (err error)))

;; --- Asset Management Functions ---

;; @desc Mints a new asset NFT and assigns it to a public agency
;; @param recipient: The principal of the agency receiving the asset
;; @param asset-type: The type of asset (e.g., "Vehicle", "Land")
;; @param description: A description of the asset
;; @param initial-status: The initial status of the asset
(define-public (mint-asset (recipient principal) (asset-type (string-ascii 50)) (description (string-utf8 512)) (initial-status (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (let ((token-id (+ u1 (var-get last-token-id)))
          (current-burn-height (get-block-info 'burn-block-height u0)))
      (try! (nft-mint? public-asset token-id recipient))
      (map-set asset-metadata token-id {
        asset-type: asset-type,
        description: description,
        registration-date: current-burn-height,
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