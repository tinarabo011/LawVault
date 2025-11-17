;; LawVault - Blockchain Legal Document Vault
;; An immutable case archive system for storing legal documents on the blockchain
;; Provides secure, timestamped, and tamper-proof storage for legal cases and documents

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_DOCUMENT_NOT_FOUND (err u101))
(define-constant ERR_CASE_NOT_FOUND (err u102))
(define-constant ERR_INVALID_DOCUMENT_HASH (err u103))
(define-constant ERR_DOCUMENT_ALREADY_EXISTS (err u104))
(define-constant ERR_CASE_ALREADY_EXISTS (err u105))
(define-constant ERR_INVALID_STATUS (err u106))
(define-constant ERR_CASE_SEALED (err u107))
(define-constant ERR_INSUFFICIENT_PERMISSIONS (err u108))

;; Document status constants
(define-constant STATUS_DRAFT u0)
(define-constant STATUS_ACTIVE u1)
(define-constant STATUS_SEALED u2)
(define-constant STATUS_ARCHIVED u3)

;; Access level constants
(define-constant ACCESS_PUBLIC u0)
(define-constant ACCESS_RESTRICTED u1)
(define-constant ACCESS_CONFIDENTIAL u2)

;; Data Variables
(define-data-var next-case-id uint u1)
(define-data-var next-document-id uint u1)
(define-data-var total-cases uint u0)
(define-data-var total-documents uint u0)

;; Data Maps
;; Legal cases storage
(define-map legal-cases
  { case-id: uint }
  {
    case-number: (string-ascii 50),
    case-title: (string-utf8 200),
    court-jurisdiction: (string-ascii 100),
    case-status: uint,
    access-level: uint,
    created-by: principal,
    created-at: uint,
    last-updated: uint,
    sealed-at: (optional uint),
    document-count: uint,
    total-size: uint
  }
)

;; Legal documents storage
(define-map legal-documents
  { document-id: uint }
  {
    case-id: uint,
    document-hash: (buff 32),
    document-title: (string-utf8 200),
    document-type: (string-ascii 50),
    file-size: uint,
    uploaded-by: principal,
    uploaded-at: uint,
    access-level: uint,
    is-evidence: bool,
    verification-status: (string-ascii 20),
    metadata: (string-utf8 500)
  }
)

;; Document hash to ID mapping for uniqueness
(define-map document-hashes
  { hash: (buff 32) }
  { document-id: uint }
)

;; Case access permissions
(define-map case-permissions
  { case-id: uint, user: principal }
  { can-read: bool, can-write: bool, granted-by: principal, granted-at: uint }
)

;; Document verification signatures
(define-map document-signatures
  { document-id: uint, signer: principal }
  { signature-hash: (buff 32), signed-at: uint, signer-role: (string-ascii 50) }
)

;; Case audit log
(define-map audit-log
  { case-id: uint, log-id: uint }
  {
    action: (string-ascii 50),
    performed-by: principal,
    timestamp: uint,
    details: (string-utf8 200)
  }
)

;; Private Functions
(define-private (is-valid-status (status uint))
  (or (is-eq status STATUS_DRAFT)
      (is-eq status STATUS_ACTIVE)
      (is-eq status STATUS_SEALED)
      (is-eq status STATUS_ARCHIVED))
)

(define-private (is-valid-access-level (level uint))
  (or (is-eq level ACCESS_PUBLIC)
      (is-eq level ACCESS_RESTRICTED)
      (is-eq level ACCESS_CONFIDENTIAL))
)

(define-private (can-access-case (case-id uint) (user principal))
  (let ((case-data (unwrap! (map-get? legal-cases { case-id: case-id }) false)))
    (or
      ;; Owner can always access
      (is-eq (get created-by case-data) user)
      ;; Contract owner can always access
      (is-eq user CONTRACT_OWNER)
      ;; Public access level
      (is-eq (get access-level case-data) ACCESS_PUBLIC)
      ;; Check explicit permissions
      (match (map-get? case-permissions { case-id: case-id, user: user })
        perms (get can-read perms)
        false
      )
    )
  )
)

(define-private (can-modify-case (case-id uint) (user principal))
  (let ((case-data (unwrap! (map-get? legal-cases { case-id: case-id }) false)))
    (and
      ;; Case must not be sealed
      (not (is-eq (get case-status case-data) STATUS_SEALED))
      (or
        ;; Owner can modify
        (is-eq (get created-by case-data) user)
        ;; Contract owner can modify
        (is-eq user CONTRACT_OWNER)
        ;; Check write permissions
        (match (map-get? case-permissions { case-id: case-id, user: user })
          perms (get can-write perms)
          false
        )
      )
    )
  )
)

(define-private (log-audit-event (case-id uint) (action (string-ascii 50)) (details (string-utf8 200)))
  (begin
    (map-set audit-log
      { case-id: case-id, log-id: stacks-block-height }
      {
        action: action,
        performed-by: tx-sender,
        timestamp: stacks-block-height,
        details: details
      }
    )
    true
  )
)

;; Public Functions

;; Create a new legal case
(define-public (create-case (case-number (string-ascii 50))
                           (case-title (string-utf8 200))
                           (court-jurisdiction (string-ascii 100))
                           (access-level uint))
  (let ((case-id (var-get next-case-id)))
    (asserts! (is-valid-access-level access-level) ERR_INVALID_STATUS)
    (map-set legal-cases
      { case-id: case-id }
      {
        case-number: case-number,
        case-title: case-title,
        court-jurisdiction: court-jurisdiction,
        case-status: STATUS_DRAFT,
        access-level: access-level,
        created-by: tx-sender,
        created-at: stacks-block-height,
        last-updated: stacks-block-height,
        sealed-at: none,
        document-count: u0,
        total-size: u0
      }
    )
    (var-set next-case-id (+ case-id u1))
    (var-set total-cases (+ (var-get total-cases) u1))
    (log-audit-event case-id "CASE_CREATED" u"New legal case created")
    (ok case-id)
  )
)

;; Upload a legal document to a case
(define-public (upload-document (case-id uint)
                               (document-hash (buff 32))
                               (document-title (string-utf8 200))
                               (document-type (string-ascii 50))
                               (file-size uint)
                               (access-level uint)
                               (is-evidence bool)
                               (metadata (string-utf8 500)))
  (let ((document-id (var-get next-document-id))
        (case-data (unwrap! (map-get? legal-cases { case-id: case-id }) ERR_CASE_NOT_FOUND)))
    (asserts! (can-modify-case case-id tx-sender) ERR_INSUFFICIENT_PERMISSIONS)
    (asserts! (is-valid-access-level access-level) ERR_INVALID_STATUS)
    (asserts! (is-none (map-get? document-hashes { hash: document-hash })) ERR_DOCUMENT_ALREADY_EXISTS)
    
    ;; Store document
    (map-set legal-documents
      { document-id: document-id }
      {
        case-id: case-id,
        document-hash: document-hash,
        document-title: document-title,
        document-type: document-type,
        file-size: file-size,
        uploaded-by: tx-sender,
        uploaded-at: stacks-block-height,
        access-level: access-level,
        is-evidence: is-evidence,
        verification-status: "pending",
        metadata: metadata
      }
    )
    
    ;; Map hash to document ID
    (map-set document-hashes { hash: document-hash } { document-id: document-id })
    
    ;; Update case statistics
    (map-set legal-cases
      { case-id: case-id }
      (merge case-data {
        document-count: (+ (get document-count case-data) u1),
        total-size: (+ (get total-size case-data) file-size),
        last-updated: stacks-block-height
      })
    )
    
    (var-set next-document-id (+ document-id u1))
    (var-set total-documents (+ (var-get total-documents) u1))
    (log-audit-event case-id "DOCUMENT_UPLOADED" u"Document added to case")
    (ok document-id)
  )
)

;; Grant access permissions to a user for a specific case
(define-public (grant-case-access (case-id uint) (user principal) (can-read bool) (can-write bool))
  (let ((case-data (unwrap! (map-get? legal-cases { case-id: case-id }) ERR_CASE_NOT_FOUND)))
    (asserts! (or (is-eq tx-sender (get created-by case-data)) (is-eq tx-sender CONTRACT_OWNER)) ERR_NOT_AUTHORIZED)
    (map-set case-permissions
      { case-id: case-id, user: user }
      {
        can-read: can-read,
        can-write: can-write,
        granted-by: tx-sender,
        granted-at: stacks-block-height
      }
    )
    (log-audit-event case-id "ACCESS_GRANTED" u"Case access permissions updated")
    (ok true)
  )
)

;; Seal a case (make it immutable)
(define-public (seal-case (case-id uint))
  (let ((case-data (unwrap! (map-get? legal-cases { case-id: case-id }) ERR_CASE_NOT_FOUND)))
    (asserts! (can-modify-case case-id tx-sender) ERR_INSUFFICIENT_PERMISSIONS)
    (asserts! (not (is-eq (get case-status case-data) STATUS_SEALED)) ERR_CASE_SEALED)
    (map-set legal-cases
      { case-id: case-id }
      (merge case-data {
        case-status: STATUS_SEALED,
        sealed-at: (some stacks-block-height),
        last-updated: stacks-block-height
      })
    )
    (log-audit-event case-id "CASE_SEALED" u"Case sealed and made immutable")
    (ok true)
  )
)

;; Verify a document with digital signature
(define-public (verify-document (document-id uint) (signature-hash (buff 32)) (signer-role (string-ascii 50)))
  (let ((doc-data (unwrap! (map-get? legal-documents { document-id: document-id }) ERR_DOCUMENT_NOT_FOUND)))
    (asserts! (can-access-case (get case-id doc-data) tx-sender) ERR_INSUFFICIENT_PERMISSIONS)
    (map-set document-signatures
      { document-id: document-id, signer: tx-sender }
      {
        signature-hash: signature-hash,
        signed-at: stacks-block-height,
        signer-role: signer-role
      }
    )
    ;; Update verification status
    (map-set legal-documents
      { document-id: document-id }
      (merge doc-data { verification-status: "verified" })
    )
    (log-audit-event (get case-id doc-data) "DOCUMENT_VERIFIED" u"Document verification completed")
    (ok true)
  )
)

;; Read Functions

;; Get case information
(define-read-only (get-case (case-id uint))
  (match (map-get? legal-cases { case-id: case-id })
    case-data 
      (if (can-access-case case-id tx-sender)
        (ok case-data)
        ERR_INSUFFICIENT_PERMISSIONS
      )
    ERR_CASE_NOT_FOUND
  )
)

;; Get document information
(define-read-only (get-document (document-id uint))
  (match (map-get? legal-documents { document-id: document-id })
    doc-data
      (if (can-access-case (get case-id doc-data) tx-sender)
        (ok doc-data)
        ERR_INSUFFICIENT_PERMISSIONS
      )
    ERR_DOCUMENT_NOT_FOUND
  )
)

;; Verify document exists by hash
(define-read-only (verify-document-hash (hash (buff 32)))
  (ok (is-some (map-get? document-hashes { hash: hash })))
)

;; Get total statistics
(define-read-only (get-vault-stats)
  (ok {
    total-cases: (var-get total-cases),
    total-documents: (var-get total-documents),
    next-case-id: (var-get next-case-id),
    next-document-id: (var-get next-document-id)
  })
)

;; Get document signature
(define-read-only (get-document-signature (document-id uint) (signer principal))
  (ok (map-get? document-signatures { document-id: document-id, signer: signer }))
)

;; Get case permissions for a user
(define-read-only (get-case-permissions (case-id uint) (user principal))
  (ok (map-get? case-permissions { case-id: case-id, user: user }))
)

