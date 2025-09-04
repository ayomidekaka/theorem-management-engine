;; theorem-management-engine
;; Provides comprehensive document tracking with decentralized access control mechanisms

;; System Constants and Error Management Framework
(define-constant PROTOCOL_OWNER tx-sender)
(define-constant ERR_INSUFFICIENT_PRIVILEGES (err u305))
(define-constant ERR_IDENTITY_VERIFICATION_FAILED (err u300))
(define-constant ERR_DOCUMENT_NOT_FOUND (err u301))
(define-constant ERR_DUPLICATE_SUBMISSION_DETECTED (err u302))
(define-constant ERR_TITLE_VALIDATION_FAILURE (err u303))
(define-constant ERR_SIZE_CONSTRAINT_VIOLATION (err u304))

;; Global Submission Counter Management
(define-data-var global-document-counter uint u0)

;; Core Data Architecture for Research Documents
(define-map research-document-registry
  { document-identifier: uint }
  {
    document-title: (string-ascii 80),
    submitting-researcher: principal,
    document-byte-size: uint,
    blockchain-height-at-submission: uint,
    research-summary: (string-ascii 256),
    topic-tags: (list 8 (string-ascii 40))
  }
)

;; Permission Management Infrastructure
(define-map researcher-access-permissions
  { document-identifier: uint, academic-user: principal }
  { access-granted: bool }
)

;; Internal Validation Logic Functions
(define-private (verify-document-presence (doc-id uint))
  (is-some (map-get? research-document-registry { document-identifier: doc-id }))
)

;; Tag Validation Helper Function
(define-private (validate-single-tag (tag (string-ascii 40)))
  (and 
    (> (len tag) u0)
    (< (len tag) u41)
  )
)

;; Comprehensive Tag List Validation
(define-private (validate-tag-collection (tag-list (list 8 (string-ascii 40))))
  (and
    (> (len tag-list) u0)
    (<= (len tag-list) u8)
    (is-eq (len (filter validate-single-tag tag-list)) (len tag-list))
  )
)

;; Ownership Verification Helper
(define-private (confirm-document-ownership (doc-id uint) (researcher principal))
  (match (map-get? research-document-registry { document-identifier: doc-id })
    document-record (is-eq (get submitting-researcher document-record) researcher)
    false
  )
)

;; Document Size Retrieval Function
(define-private (extract-document-size (doc-id uint))
  (default-to u0 
    (get document-byte-size 
      (map-get? research-document-registry { document-identifier: doc-id })
    )
  )
)

;; Enhanced Research Submission Validation System
(define-public (validate-research-parameters (title (string-ascii 80)) (size uint) (summary (string-ascii 256)) (tags (list 8 (string-ascii 40))))
  (begin
    ;; Title constraint verification
    (asserts! (> (len title) u0) ERR_TITLE_VALIDATION_FAILURE)
    (asserts! (< (len title) u81) ERR_TITLE_VALIDATION_FAILURE)

    ;; Size boundary validation
    (asserts! (> size u0) ERR_SIZE_CONSTRAINT_VIOLATION)
    (asserts! (< size u2000000000) ERR_SIZE_CONSTRAINT_VIOLATION)

    ;; Summary length verification
    (asserts! (> (len summary) u0) ERR_TITLE_VALIDATION_FAILURE)
    (asserts! (< (len summary) u257) ERR_TITLE_VALIDATION_FAILURE)

    ;; Tag structure validation
    (asserts! (validate-tag-collection tags) ERR_TITLE_VALIDATION_FAILURE)

    ;; Validation complete
    (ok true)
  )
)

;; Primary Document Registration Interface
(define-public (submit-research-document (title (string-ascii 80)) (size uint) (summary (string-ascii 256)) (tags (list 8 (string-ascii 40))))
  (let
    (
      (new-document-id (+ (var-get global-document-counter) u1))
    )
    ;; Parameter validation checkpoint
    (asserts! (> (len title) u0) ERR_TITLE_VALIDATION_FAILURE)
    (asserts! (< (len title) u81) ERR_TITLE_VALIDATION_FAILURE)
    (asserts! (> size u0) ERR_SIZE_CONSTRAINT_VIOLATION)
    (asserts! (< size u2000000000) ERR_SIZE_CONSTRAINT_VIOLATION)
    (asserts! (> (len summary) u0) ERR_TITLE_VALIDATION_FAILURE)
    (asserts! (< (len summary) u257) ERR_TITLE_VALIDATION_FAILURE)
    (asserts! (validate-tag-collection tags) ERR_TITLE_VALIDATION_FAILURE)

    ;; Document registration in blockchain storage
    (map-insert research-document-registry
      { document-identifier: new-document-id }
      {
        document-title: title,
        submitting-researcher: tx-sender,
        document-byte-size: size,
        blockchain-height-at-submission: block-height,
        research-summary: summary,
        topic-tags: tags
      }
    )

    ;; Initialize access control for submitter
    (map-insert researcher-access-permissions
      { document-identifier: new-document-id, academic-user: tx-sender }
      { access-granted: true }
    )

    ;; Increment global tracking counter
    (var-set global-document-counter new-document-id)
    (ok new-document-id)
  )
)

;; Secondary Registration Function with Enhanced Structure
(define-public (register-academic-work (title (string-ascii 80)) (size uint) (summary (string-ascii 256)) (tags (list 8 (string-ascii 40))))
  (let
    (
      (assigned-work-id (+ (var-get global-document-counter) u1))
    )
    ;; Multi-layer validation framework
    (asserts! (> (len title) u0) ERR_TITLE_VALIDATION_FAILURE)
    (asserts! (< (len title) u81) ERR_TITLE_VALIDATION_FAILURE)
    (asserts! (> size u0) ERR_SIZE_CONSTRAINT_VIOLATION)
    (asserts! (< size u2000000000) ERR_SIZE_CONSTRAINT_VIOLATION)
    (asserts! (> (len summary) u0) ERR_TITLE_VALIDATION_FAILURE)
    (asserts! (< (len summary) u257) ERR_TITLE_VALIDATION_FAILURE)
    (asserts! (validate-tag-collection tags) ERR_TITLE_VALIDATION_FAILURE)

    ;; Academic work registration process
    (map-insert research-document-registry
      { document-identifier: assigned-work-id }
      {
        document-title: title,
        submitting-researcher: tx-sender,
        document-byte-size: size,
        blockchain-height-at-submission: block-height,
        research-summary: summary,
        topic-tags: tags
      }
    )

    ;; Access privilege initialization
    (map-insert researcher-access-permissions
      { document-identifier: assigned-work-id, academic-user: tx-sender }
      { access-granted: true }
    )

    ;; Counter state update
    (var-set global-document-counter assigned-work-id)
    (ok assigned-work-id)
  )
)

;; Document Metadata Modification Interface
(define-public (modify-document-metadata (doc-id uint) (updated-title (string-ascii 80)) (updated-size uint) (updated-summary (string-ascii 256)) (updated-tags (list 8 (string-ascii 40))))
  (let
    (
      (existing-document (unwrap! (map-get? research-document-registry { document-identifier: doc-id }) ERR_DOCUMENT_NOT_FOUND))
    )
    ;; Document existence verification
    (asserts! (verify-document-presence doc-id) ERR_DOCUMENT_NOT_FOUND)
    ;; Authorization checkpoint
    (asserts! (is-eq (get submitting-researcher existing-document) tx-sender) ERR_INSUFFICIENT_PRIVILEGES)

    ;; Updated metadata validation
    (asserts! (> (len updated-title) u0) ERR_TITLE_VALIDATION_FAILURE)
    (asserts! (< (len updated-title) u81) ERR_TITLE_VALIDATION_FAILURE)
    (asserts! (> updated-size u0) ERR_SIZE_CONSTRAINT_VIOLATION)
    (asserts! (< updated-size u2000000000) ERR_SIZE_CONSTRAINT_VIOLATION)
    (asserts! (> (len updated-summary) u0) ERR_TITLE_VALIDATION_FAILURE)
    (asserts! (< (len updated-summary) u257) ERR_TITLE_VALIDATION_FAILURE)
    (asserts! (validate-tag-collection updated-tags) ERR_TITLE_VALIDATION_FAILURE)

    ;; Metadata update execution with preservation of immutable fields
    (map-set research-document-registry
      { document-identifier: doc-id }
      (merge existing-document { 
        document-title: updated-title, 
        document-byte-size: updated-size, 
        research-summary: updated-summary, 
        topic-tags: updated-tags 
      })
    )
    (ok true)
  )
)

;; Document Removal Function
(define-public (remove-research-document (doc-id uint))
  (let
    (
      (target-document (unwrap! (map-get? research-document-registry { document-identifier: doc-id }) ERR_DOCUMENT_NOT_FOUND))
    )
    ;; Existence verification
    (asserts! (verify-document-presence doc-id) ERR_DOCUMENT_NOT_FOUND)
    ;; Permission validation
    (asserts! (is-eq (get submitting-researcher target-document) tx-sender) ERR_INSUFFICIENT_PRIVILEGES)

    ;; Document deletion from registry
    (map-delete research-document-registry { document-identifier: doc-id })
    (ok true)
  )
)

;; User Interface Display Generation Functions

;; Comprehensive Document View Constructor
(define-public (build-document-display (doc-id uint))
  (let
    (
      (document-record (unwrap! (map-get? research-document-registry { document-identifier: doc-id }) ERR_DOCUMENT_NOT_FOUND))
    )
    ;; Interface display data structure
    (ok {
      page-title: "Scientific Paper Details",
      paper-title: (get document-title document-record),
      paper-author: (get submitting-researcher document-record),
      paper-abstract: (get research-summary document-record),
      paper-keywords: (get topic-tags document-record)
    })
  )
)

;; Document Presentation Data Generator
(define-public (construct-document-view (doc-id uint))
  (let
    (
      (document-record (unwrap! (map-get? research-document-registry { document-identifier: doc-id }) ERR_DOCUMENT_NOT_FOUND))
    )
    ;; Formatted presentation structure
    (ok {
      title: (get document-title document-record),
      author: (get submitting-researcher document-record),
      size: (get document-byte-size document-record),
      abstract: (get research-summary document-record),
      keywords: (get topic-tags document-record)
    })
  )
)

;; Optimized Data Retrieval Functions

;; Essential Document Information Extractor
(define-public (fetch-document-essentials (doc-id uint))
  (let
    (
      (document-record (unwrap! (map-get? research-document-registry { document-identifier: doc-id }) ERR_DOCUMENT_NOT_FOUND))
    )
    ;; Core information subset
    (ok {
      paper-title: (get document-title document-record),
      paper-author: (get submitting-researcher document-record),
      paper-size: (get document-byte-size document-record)
    })
  )
)
;; Provides fundamental document identification data with minimal computational overhead

;; Streamlined Document Lookup Function
(define-public (get-document-basics (doc-id uint))
  (let
    (
      (document-record (unwrap! (map-get? research-document-registry { document-identifier: doc-id }) ERR_DOCUMENT_NOT_FOUND))
    )
    ;; Minimal identification data for optimal performance
    (ok {
      paper-title: (get document-title document-record),
      paper-author: (get submitting-researcher document-record)
    })
  )
)
;; Delivers only critical identification elements for maximum efficiency

;; Dedicated Summary Retrieval Function
(define-public (extract-document-summary (doc-id uint))
  (let
    (
      (document-record (unwrap! (map-get? research-document-registry { document-identifier: doc-id }) ERR_DOCUMENT_NOT_FOUND))
    )
    (ok (get research-summary document-record))
  )
)

