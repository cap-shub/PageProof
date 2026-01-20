;; title: PageProof
;; version: 1.0.0
;; summary: NFT-based authentication system for rare books
;; description: Issues unique NFTs for rare books, creating a cryptographic,
;;              on-chain record of authenticity and publishing history.

;; traits
;; SIP-009 NFT Trait Definition (for local development)
;; In production, replace with: (impl-trait 'SP2PABAF9FTAJYNFZH93XENAJ8FVY99RRM50D2JG9.nft-trait.nft-trait)
(define-trait nft-trait
    (
        ;; Last token ID
        (get-last-token-id () (response uint uint))
        ;; URI for metadata
        (get-token-uri (uint) (response (optional (string-utf8 256)) uint))
        ;; Owner of token
        (get-owner (uint) (response (optional principal) uint))
        ;; Transfer
        (transfer (uint principal principal) (response bool uint))
    )
)

;; token definitions
(define-non-fungible-token book-certificate uint)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-NOT-OWNER (err u103))
(define-constant ERR-INVALID-INPUT (err u104))
(define-constant ERR-TRANSFER-FAILED (err u105))

;; data vars
(define-data-var last-token-id uint u0)
(define-data-var contract-paused bool false)

;; data maps
;; Book metadata storage
(define-map book-metadata uint {
    title: (string-utf8 256),
    author: (string-utf8 128),
    isbn: (string-ascii 20),
    publication-year: uint,
    edition: (string-utf8 64),
    publisher: (string-utf8 128),
    condition-grade: (string-ascii 10),
    metadata-uri: (string-utf8 256),
    registered-at: uint,
    registrar: principal
})

;; Publishing history - tracks ownership and provenance
(define-map provenance-history uint (list 50 {
    owner: principal,
    timestamp: uint,
    notes: (string-utf8 256)
}))

;; ISBN to token-id mapping for quick lookup
(define-map isbn-to-token (string-ascii 20) uint)

;; Authorized registrars who can mint new certificates
(define-map authorized-registrars principal bool)

;; public functions

;; Mint a new book certificate NFT
(define-public (mint-book-certificate
    (title (string-utf8 256))
    (author (string-utf8 128))
    (isbn (string-ascii 20))
    (publication-year uint)
    (edition (string-utf8 64))
    (publisher (string-utf8 128))
    (condition-grade (string-ascii 10))
    (metadata-uri (string-utf8 256))
    (recipient principal))
    (let
        (
            (token-id (+ (var-get last-token-id) u1))
        )
        ;; Check authorization
        (asserts! (or (is-eq tx-sender CONTRACT-OWNER)
                      (default-to false (map-get? authorized-registrars tx-sender)))
                  ERR-NOT-AUTHORIZED)
        ;; Check contract is not paused
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
        ;; Check ISBN is not already registered
        (asserts! (is-none (map-get? isbn-to-token isbn)) ERR-ALREADY-EXISTS)
        ;; Validate inputs
        (asserts! (> publication-year u0) ERR-INVALID-INPUT)

        ;; Mint the NFT
        (try! (nft-mint? book-certificate token-id recipient))

        ;; Store book metadata
        (map-set book-metadata token-id {
            title: title,
            author: author,
            isbn: isbn,
            publication-year: publication-year,
            edition: edition,
            publisher: publisher,
            condition-grade: condition-grade,
            metadata-uri: metadata-uri,
            registered-at: stacks-block-height,
            registrar: tx-sender
        })

        ;; Initialize provenance history
        (map-set provenance-history token-id (list {
            owner: recipient,
            timestamp: stacks-block-height,
            notes: u"Initial registration and certification"
        }))

        ;; Map ISBN to token ID
        (map-set isbn-to-token isbn token-id)

        ;; Update last token ID
        (var-set last-token-id token-id)

        (ok token-id)
    )
)

;; Transfer book certificate with provenance tracking
(define-public (transfer (token-id uint) (sender principal) (recipient principal))
    (let
        (
            (current-history (default-to (list) (map-get? provenance-history token-id)))
        )
        ;; Verify sender owns the token
        (asserts! (is-eq (some sender) (nft-get-owner? book-certificate token-id)) ERR-NOT-OWNER)
        ;; Verify tx-sender is authorized
        (asserts! (or (is-eq tx-sender sender) (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
        ;; Check contract is not paused
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)

        ;; Transfer the NFT
        (try! (nft-transfer? book-certificate token-id sender recipient))

        ;; Update provenance history
        (map-set provenance-history token-id
            (unwrap! (as-max-len? (append current-history {
                owner: recipient,
                timestamp: stacks-block-height,
                notes: u"Ownership transferred"
            }) u50) ERR-TRANSFER-FAILED))

        (ok true)
    )
)

;; Transfer with custom provenance note
(define-public (transfer-with-note
    (token-id uint)
    (sender principal)
    (recipient principal)
    (note (string-utf8 256)))
    (let
        (
            (current-history (default-to (list) (map-get? provenance-history token-id)))
        )
        ;; Verify sender owns the token
        (asserts! (is-eq (some sender) (nft-get-owner? book-certificate token-id)) ERR-NOT-OWNER)
        ;; Verify tx-sender is authorized
        (asserts! (or (is-eq tx-sender sender) (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
        ;; Check contract is not paused
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)

        ;; Transfer the NFT
        (try! (nft-transfer? book-certificate token-id sender recipient))

        ;; Update provenance history with custom note
        (map-set provenance-history token-id
            (unwrap! (as-max-len? (append current-history {
                owner: recipient,
                timestamp: stacks-block-height,
                notes: note
            }) u50) ERR-TRANSFER-FAILED))

        (ok true)
    )
)

;; Update book condition grade (owner only)
(define-public (update-condition-grade (token-id uint) (new-grade (string-ascii 10)))
    (let
        (
            (book-info (unwrap! (map-get? book-metadata token-id) ERR-NOT-FOUND))
            (owner (unwrap! (nft-get-owner? book-certificate token-id) ERR-NOT-FOUND))
        )
        ;; Only owner can update condition
        (asserts! (is-eq tx-sender owner) ERR-NOT-OWNER)

        ;; Update the condition grade
        (map-set book-metadata token-id (merge book-info { condition-grade: new-grade }))

        (ok true)
    )
)

;; Update metadata URI (owner only)
(define-public (update-metadata-uri (token-id uint) (new-uri (string-utf8 256)))
    (let
        (
            (book-info (unwrap! (map-get? book-metadata token-id) ERR-NOT-FOUND))
            (owner (unwrap! (nft-get-owner? book-certificate token-id) ERR-NOT-FOUND))
        )
        ;; Only owner can update metadata URI
        (asserts! (is-eq tx-sender owner) ERR-NOT-OWNER)

        ;; Update the metadata URI
        (map-set book-metadata token-id (merge book-info { metadata-uri: new-uri }))

        (ok true)
    )
)

;; Admin: Add authorized registrar
(define-public (add-registrar (registrar principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set authorized-registrars registrar true)
        (ok true)
    )
)

;; Admin: Remove authorized registrar
(define-public (remove-registrar (registrar principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-delete authorized-registrars registrar)
        (ok true)
    )
)

;; Admin: Pause/unpause contract
(define-public (set-paused (paused bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set contract-paused paused)
        (ok true)
    )
)

;; read only functions

;; Get the owner of a book certificate
(define-read-only (get-owner (token-id uint))
    (ok (nft-get-owner? book-certificate token-id))
)

;; Get book metadata by token ID
(define-read-only (get-book-metadata (token-id uint))
    (map-get? book-metadata token-id)
)

;; Get token ID by ISBN
(define-read-only (get-token-by-isbn (isbn (string-ascii 20)))
    (map-get? isbn-to-token isbn)
)

;; Get provenance history for a book
(define-read-only (get-provenance-history (token-id uint))
    (map-get? provenance-history token-id)
)

;; Get the last minted token ID
(define-read-only (get-last-token-id)
    (ok (var-get last-token-id))
)

;; Check if a registrar is authorized
(define-read-only (is-registrar (registrar principal))
    (default-to false (map-get? authorized-registrars registrar))
)

;; Check if contract is paused
(define-read-only (is-paused)
    (var-get contract-paused)
)

;; Get token URI (for NFT trait compliance)
(define-read-only (get-token-uri (token-id uint))
    (match (map-get? book-metadata token-id)
        book-info (ok (some (get metadata-uri book-info)))
        (ok none)
    )
)

;; Verify book authenticity - returns full certificate details if valid
(define-read-only (verify-book-certificate (token-id uint))
    (match (map-get? book-metadata token-id)
        book-info (ok {
            is-valid: true,
            owner: (nft-get-owner? book-certificate token-id),
            metadata: book-info,
            provenance: (map-get? provenance-history token-id)
        })
        ERR-NOT-FOUND
    )
)

;; private functions
;; None required for this implementation
