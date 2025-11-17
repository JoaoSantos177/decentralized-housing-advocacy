;; Housing Advocacy Hub
;; Manages housing advocacy campaigns, tenant rights, and affordable housing policy tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u600))
(define-constant err-not-found (err u601))
(define-constant err-unauthorized (err u602))
(define-constant err-invalid-input (err u603))
(define-constant err-already-signed (err u604))

;; Data Variables
(define-data-var campaign-counter uint u0)
(define-data-var policy-counter uint u0)
(define-data-var resource-counter uint u0)
(define-data-var case-counter uint u0)

;; Data Maps

;; Advocacy campaigns
(define-map campaigns
  uint
  {
    title: (string-ascii 150),
    goal: (string-ascii 250),
    organizer: principal,
    target-signatures: uint,
    current-signatures: uint,
    housing-issue: (string-ascii 50),
    active: bool,
    created-at: uint
  }
)

;; Campaign signatures
(define-map campaign-signatures
  { campaign-id: uint, signer: principal }
  {
    signed-at: uint,
    testimonial: (string-ascii 300),
    share-story: bool
  }
)

;; Affordable housing policies
(define-map policies
  uint
  {
    title: (string-ascii 150),
    description: (string-ascii 300),
    jurisdiction: (string-ascii 100),
    status: (string-ascii 30),
    supporter-count: uint,
    advocate: principal,
    last-updated: uint
  }
)

;; Policy supporters
(define-map policy-supporters
  { policy-id: uint, supporter: principal }
  {
    supported-at: uint,
    advocacy-actions: uint
  }
)

;; Tenant rights resources
(define-map resources
  uint
  {
    title: (string-ascii 150),
    category: (string-ascii 50),
    content: (string-ascii 500),
    creator: principal,
    views: uint,
    helpful-count: uint,
    created-at: uint
  }
)

;; Tenant assistance cases
(define-map assistance-cases
  uint
  {
    tenant: principal,
    issue-type: (string-ascii 50),
    description: (string-ascii 300),
    status: (string-ascii 30),
    volunteer-assigned: (optional principal),
    resolved: bool,
    created-at: uint,
    resolved-at: uint
  }
)

;; Volunteers
(define-map volunteers
  principal
  {
    registered: bool,
    expertise: (string-ascii 100),
    cases-handled: uint,
    hours-contributed: uint,
    rating: uint
  }
)

;; Community organizing events
(define-map events
  uint
  {
    name: (string-ascii 100),
    organizer: principal,
    event-type: (string-ascii 50),
    attendees: uint,
    impact-description: (string-ascii 200),
    scheduled-date: uint
  }
)

;; Tenant education tracking
(define-map tenant-education
  principal
  {
    resources-viewed: uint,
    workshops-attended: uint,
    rights-knowledge-score: uint,
    certified: bool
  }
)

;; Advocacy impact metrics
(define-map impact-tracking
  principal
  {
    campaigns-supported: uint,
    policies-advocated: uint,
    tenants-helped: uint,
    advocacy-level: uint
  }
)

;; Read-only functions

(define-read-only (get-campaign (campaign-id uint))
  (map-get? campaigns campaign-id)
)

(define-read-only (get-policy (policy-id uint))
  (map-get? policies policy-id)
)

(define-read-only (get-resource (resource-id uint))
  (map-get? resources resource-id)
)

(define-read-only (get-assistance-case (case-id uint))
  (map-get? assistance-cases case-id)
)

(define-read-only (get-volunteer (volunteer principal))
  (map-get? volunteers volunteer)
)

(define-read-only (has-signed-campaign (campaign-id uint) (signer principal))
  (is-some (map-get? campaign-signatures { campaign-id: campaign-id, signer: signer }))
)

(define-read-only (get-tenant-education (tenant principal))
  (map-get? tenant-education tenant)
)

(define-read-only (get-impact-metrics (advocate principal))
  (map-get? impact-tracking advocate)
)

;; Public functions

;; Create advocacy campaign
(define-public (create-campaign
  (title (string-ascii 150))
  (goal (string-ascii 250))
  (target-signatures uint)
  (housing-issue (string-ascii 50))
)
  (let
    (
      (campaign-id (+ (var-get campaign-counter) u1))
    )
    (asserts! (> target-signatures u0) err-invalid-input)
    (var-set campaign-counter campaign-id)
    (ok (map-set campaigns campaign-id
      {
        title: title,
        goal: goal,
        organizer: tx-sender,
        target-signatures: target-signatures,
        current-signatures: u0,
        housing-issue: housing-issue,
        active: true,
        created-at: stacks-block-height
      }
    ))
  )
)

;; Sign campaign
(define-public (sign-campaign
  (campaign-id uint)
  (testimonial (string-ascii 300))
  (share-story bool)
)
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
      (impact (default-to
        { campaigns-supported: u0, policies-advocated: u0, tenants-helped: u0, advocacy-level: u1 }
        (map-get? impact-tracking tx-sender)
      ))
    )
    (asserts! (get active campaign) err-invalid-input)
    (asserts! (not (has-signed-campaign campaign-id tx-sender)) err-already-signed)
    (map-set campaign-signatures
      { campaign-id: campaign-id, signer: tx-sender }
      {
        signed-at: stacks-block-height,
        testimonial: testimonial,
        share-story: share-story
      }
    )
    (map-set campaigns campaign-id
      (merge campaign { current-signatures: (+ (get current-signatures campaign) u1) })
    )
    (ok (map-set impact-tracking tx-sender
      (merge impact { campaigns-supported: (+ (get campaigns-supported impact) u1) })
    ))
  )
)

;; Track affordable housing policy
(define-public (track-policy
  (title (string-ascii 150))
  (description (string-ascii 300))
  (jurisdiction (string-ascii 100))
  (status (string-ascii 30))
)
  (let
    (
      (policy-id (+ (var-get policy-counter) u1))
    )
    (var-set policy-counter policy-id)
    (ok (map-set policies policy-id
      {
        title: title,
        description: description,
        jurisdiction: jurisdiction,
        status: status,
        supporter-count: u0,
        advocate: tx-sender,
        last-updated: stacks-block-height
      }
    ))
  )
)

;; Support policy
(define-public (support-policy (policy-id uint))
  (let
    (
      (policy (unwrap! (map-get? policies policy-id) err-not-found))
      (impact (default-to
        { campaigns-supported: u0, policies-advocated: u0, tenants-helped: u0, advocacy-level: u1 }
        (map-get? impact-tracking tx-sender)
      ))
    )
    (map-set policy-supporters
      { policy-id: policy-id, supporter: tx-sender }
      {
        supported-at: stacks-block-height,
        advocacy-actions: u1
      }
    )
    (map-set policies policy-id
      (merge policy { supporter-count: (+ (get supporter-count policy) u1) })
    )
    (ok (map-set impact-tracking tx-sender
      (merge impact { policies-advocated: (+ (get policies-advocated impact) u1) })
    ))
  )
)

;; Add tenant rights resource
(define-public (add-resource
  (title (string-ascii 150))
  (category (string-ascii 50))
  (content (string-ascii 500))
)
  (let
    (
      (resource-id (+ (var-get resource-counter) u1))
    )
    (var-set resource-counter resource-id)
    (ok (map-set resources resource-id
      {
        title: title,
        category: category,
        content: content,
        creator: tx-sender,
        views: u0,
        helpful-count: u0,
        created-at: stacks-block-height
      }
    ))
  )
)

;; View resource
(define-public (view-resource (resource-id uint))
  (let
    (
      (resource (unwrap! (map-get? resources resource-id) err-not-found))
      (education (default-to
        { resources-viewed: u0, workshops-attended: u0, rights-knowledge-score: u0, certified: false }
        (map-get? tenant-education tx-sender)
      ))
    )
    (map-set resources resource-id
      (merge resource { views: (+ (get views resource) u1) })
    )
    (ok (map-set tenant-education tx-sender
      (merge education { resources-viewed: (+ (get resources-viewed education) u1) })
    ))
  )
)

;; Mark resource as helpful
(define-public (mark-helpful (resource-id uint))
  (let
    (
      (resource (unwrap! (map-get? resources resource-id) err-not-found))
    )
    (ok (map-set resources resource-id
      (merge resource { helpful-count: (+ (get helpful-count resource) u1) })
    ))
  )
)

;; Register as volunteer
(define-public (register-volunteer (expertise (string-ascii 100)))
  (ok (map-set volunteers tx-sender
    {
      registered: true,
      expertise: expertise,
      cases-handled: u0,
      hours-contributed: u0,
      rating: u50
    }
  ))
)

;; Create assistance case
(define-public (create-assistance-case
  (issue-type (string-ascii 50))
  (description (string-ascii 300))
)
  (let
    (
      (case-id (+ (var-get case-counter) u1))
    )
    (var-set case-counter case-id)
    (ok (map-set assistance-cases case-id
      {
        tenant: tx-sender,
        issue-type: issue-type,
        description: description,
        status: "open",
        volunteer-assigned: none,
        resolved: false,
        created-at: stacks-block-height,
        resolved-at: u0
      }
    ))
  )
)

;; Assign volunteer to case
(define-public (assign-volunteer (case-id uint) (volunteer principal))
  (let
    (
      (case-data (unwrap! (map-get? assistance-cases case-id) err-not-found))
      (volunteer-data (unwrap! (map-get? volunteers volunteer) err-not-found))
    )
    (asserts! (get registered volunteer-data) err-unauthorized)
    (ok (map-set assistance-cases case-id
      (merge case-data { volunteer-assigned: (some volunteer), status: "assigned" })
    ))
  )
)

;; Resolve case
(define-public (resolve-case (case-id uint))
  (let
    (
      (case-data (unwrap! (map-get? assistance-cases case-id) err-not-found))
      (volunteer (unwrap! (get volunteer-assigned case-data) err-not-found))
      (volunteer-data (unwrap! (map-get? volunteers volunteer) err-not-found))
      (impact (default-to
        { campaigns-supported: u0, policies-advocated: u0, tenants-helped: u0, advocacy-level: u1 }
        (map-get? impact-tracking volunteer)
      ))
    )
    (asserts! (is-eq tx-sender volunteer) err-unauthorized)
    (map-set assistance-cases case-id
      (merge case-data { resolved: true, status: "resolved", resolved-at: stacks-block-height })
    )
    (map-set volunteers volunteer
      (merge volunteer-data { cases-handled: (+ (get cases-handled volunteer-data) u1) })
    )
    (ok (map-set impact-tracking volunteer
      (merge impact { tenants-helped: (+ (get tenants-helped impact) u1) })
    ))
  )
)

;; Update policy status
(define-public (update-policy-status (policy-id uint) (new-status (string-ascii 30)))
  (let
    (
      (policy (unwrap! (map-get? policies policy-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get advocate policy)) err-unauthorized)
    (ok (map-set policies policy-id
      (merge policy { status: new-status, last-updated: stacks-block-height })
    ))
  )
)

;; Log volunteer hours
(define-public (log-hours (hours uint))
  (let
    (
      (volunteer-data (unwrap! (map-get? volunteers tx-sender) err-not-found))
    )
    (ok (map-set volunteers tx-sender
      (merge volunteer-data { hours-contributed: (+ (get hours-contributed volunteer-data) hours) })
    ))
  )
)
