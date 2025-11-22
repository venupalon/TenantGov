;; title: TenantGov
;; version: 1.0.0
;; summary: Tenant voting contract for building management policies and community governance
;; description: A comprehensive contract for tenant governance with voting mechanisms,
;; dispute resolution, and multi-sig landlord-tenant coordination

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-not-registered (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-proposal-not-found (err u105))
(define-constant err-proposal-closed (err u106))
(define-constant err-invalid-threshold (err u107))
(define-constant err-dispute-not-found (err u108))
(define-constant err-dispute-resolved (err u109))
(define-constant err-insufficient-signatures (err u110))
(define-constant err-already-signed (err u111))
(define-constant err-invalid-status (err u112))

;; Voting period in blocks (approximately 1 week with 10-minute blocks)
(define-constant voting-period u1008)

;; data vars
(define-data-var proposal-nonce uint u0)
(define-data-var dispute-nonce uint u0)
(define-data-var multisig-threshold uint u2)
(define-data-var total-tenants uint u0)

;; data maps

;; Tenant registration
(define-map tenants
  principal
  {
    registered-at: uint,
    unit-number: (string-ascii 20),
    is-active: bool,
    voting-power: uint
  }
)

;; Landlord registration (multi-sig support)
(define-map landlords
  principal
  {
    is-active: bool,
    registered-at: uint
  }
)

;; Proposals for building management and governance
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-utf8 100),
    description: (string-utf8 500),
    category: (string-ascii 20),
    created-at: uint,
    expires-at: uint,
    yes-votes: uint,
    no-votes: uint,
    is-active: bool,
    is-passed: bool,
    required-threshold: uint
  }
)

;; Track individual votes
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, voted-at: uint }
)

;; Dispute resolution system
(define-map disputes
  uint
  {
    initiator: principal,
    respondent: principal,
    description: (string-utf8 500),
    category: (string-ascii 20),
    created-at: uint,
    is-resolved: bool,
    resolution: (optional (string-utf8 500)),
    resolved-by: (optional principal),
    resolved-at: (optional uint)
  }
)

;; Multi-sig actions (for major decisions requiring landlord-tenant coordination)
(define-map multisig-actions
  uint
  {
    action-type: (string-ascii 30),
    description: (string-utf8 300),
    created-at: uint,
    created-by: principal,
    signatures-count: uint,
    is-executed: bool,
    data: (string-utf8 500)
  }
)

;; Track signatures for multi-sig actions
(define-map multisig-signatures
  { action-id: uint, signer: principal }
  { signed-at: uint }
)

;; public functions

;; Tenant management
(define-public (register-tenant (unit-number (string-ascii 20)) (voting-power uint))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-eq caller contract-owner) err-owner-only)
    (asserts! (is-none (map-get? tenants tx-sender)) err-already-registered)
    (map-set tenants tx-sender
      {
        registered-at: stacks-block-height,
        unit-number: unit-number,
        is-active: true,
        voting-power: voting-power
      }
    )
    (var-set total-tenants (+ (var-get total-tenants) u1))
    (ok true)
  )
)

(define-public (register-self-as-tenant (unit-number (string-ascii 20)))
  (begin
    (asserts! (is-none (map-get? tenants tx-sender)) err-already-registered)
    (map-set tenants tx-sender
      {
        registered-at: stacks-block-height,
        unit-number: unit-number,
        is-active: true,
        voting-power: u1
      }
    )
    (var-set total-tenants (+ (var-get total-tenants) u1))
    (ok true)
  )
)

(define-public (deactivate-tenant (tenant principal))
  (let
    (
      (tenant-data (unwrap! (map-get? tenants tenant) err-not-registered))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set tenants tenant (merge tenant-data { is-active: false }))
    (ok true)
  )
)

;; Landlord management
(define-public (register-landlord (landlord principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? landlords landlord)) err-already-registered)
    (map-set landlords landlord
      {
        is-active: true,
        registered-at: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (deactivate-landlord (landlord principal))
  (let
    (
      (landlord-data (unwrap! (map-get? landlords landlord) err-not-registered))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set landlords landlord (merge landlord-data { is-active: false }))
    (ok true)
  )
)

;; Proposal management
(define-public (create-proposal
  (title (string-utf8 100))
  (description (string-utf8 500))
  (category (string-ascii 20))
  (required-threshold uint))
  (let
    (
      (proposal-id (var-get proposal-nonce))
      (tenant-data (unwrap! (map-get? tenants tx-sender) err-not-registered))
    )
    (asserts! (get is-active tenant-data) err-not-authorized)
    (asserts! (and (> required-threshold u0) (<= required-threshold u100)) err-invalid-threshold)
    (map-set proposals proposal-id
      {
        proposer: tx-sender,
        title: title,
        description: description,
        category: category,
        created-at: stacks-block-height,
        expires-at: (+ stacks-block-height voting-period),
        yes-votes: u0,
        no-votes: u0,
        is-active: true,
        is-passed: false,
        required-threshold: required-threshold
      }
    )
    (var-set proposal-nonce (+ proposal-id u1))
    (ok proposal-id)
  )
)

(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (tenant-data (unwrap! (map-get? tenants tx-sender) err-not-registered))
      (voting-power (get voting-power tenant-data))
    )
    (asserts! (get is-active tenant-data) err-not-authorized)
    (asserts! (get is-active proposal) err-proposal-closed)
    (asserts! (< stacks-block-height (get expires-at proposal)) err-proposal-closed)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) err-already-voted)

    ;; Record the vote
    (map-set votes { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-yes, voted-at: stacks-block-height }
    )

    ;; Update proposal vote counts
    (map-set proposals proposal-id
      (merge proposal
        (if vote-yes
          { yes-votes: (+ (get yes-votes proposal) voting-power) }
          { no-votes: (+ (get no-votes proposal) voting-power) }
        )
      )
    )
    (ok true)
  )
)

(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
      (yes-percentage (if (> total-votes u0)
        (/ (* (get yes-votes proposal) u100) total-votes)
        u0
      ))
    )
    (asserts! (get is-active proposal) err-proposal-closed)
    (asserts! (>= stacks-block-height (get expires-at proposal)) err-invalid-status)

    (map-set proposals proposal-id
      (merge proposal
        {
          is-active: false,
          is-passed: (>= yes-percentage (get required-threshold proposal))
        }
      )
    )
    (ok (>= yes-percentage (get required-threshold proposal)))
  )
)

;; Dispute resolution
(define-public (create-dispute
  (respondent principal)
  (description (string-utf8 500))
  (category (string-ascii 20)))
  (let
    (
      (dispute-id (var-get dispute-nonce))
      (tenant-data (map-get? tenants tx-sender))
      (landlord-data (map-get? landlords tx-sender))
    )
    ;; Must be either tenant or landlord to create dispute
    (asserts! (or (is-some tenant-data) (is-some landlord-data)) err-not-authorized)

    (map-set disputes dispute-id
      {
        initiator: tx-sender,
        respondent: respondent,
        description: description,
        category: category,
        created-at: stacks-block-height,
        is-resolved: false,
        resolution: none,
        resolved-by: none,
        resolved-at: none
      }
    )
    (var-set dispute-nonce (+ dispute-id u1))
    (ok dispute-id)
  )
)

(define-public (resolve-dispute
  (dispute-id uint)
  (resolution (string-utf8 500)))
  (let
    (
      (dispute (unwrap! (map-get? disputes dispute-id) err-dispute-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get is-resolved dispute)) err-dispute-resolved)

    (map-set disputes dispute-id
      (merge dispute
        {
          is-resolved: true,
          resolution: (some resolution),
          resolved-by: (some tx-sender),
          resolved-at: (some stacks-block-height)
        }
      )
    )
    (ok true)
  )
)

;; Multi-sig coordination
(define-public (set-multisig-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-threshold u0) err-invalid-threshold)
    (var-set multisig-threshold new-threshold)
    (ok true)
  )
)

(define-public (create-multisig-action
  (action-type (string-ascii 30))
  (description (string-utf8 300))
  (data (string-utf8 500)))
  (let
    (
      (action-id (+ (var-get proposal-nonce) (var-get dispute-nonce)))
      (landlord-data (map-get? landlords tx-sender))
      (tenant-data (map-get? tenants tx-sender))
    )
    ;; Must be either landlord or tenant to create multisig action
    (asserts! (or (is-some landlord-data) (is-some tenant-data)) err-not-authorized)

    (map-set multisig-actions action-id
      {
        action-type: action-type,
        description: description,
        created-at: stacks-block-height,
        created-by: tx-sender,
        signatures-count: u0,
        is-executed: false,
        data: data
      }
    )
    (ok action-id)
  )
)

(define-public (sign-multisig-action (action-id uint))
  (let
    (
      (action (unwrap! (map-get? multisig-actions action-id) err-proposal-not-found))
      (landlord-data (map-get? landlords tx-sender))
    )
    ;; Only landlords can sign multisig actions
    (asserts! (is-some landlord-data) err-not-authorized)
    (asserts! (get is-active (unwrap! landlord-data err-not-authorized)) err-not-authorized)
    (asserts! (not (get is-executed action)) err-proposal-closed)
    (asserts! (is-none (map-get? multisig-signatures { action-id: action-id, signer: tx-sender })) err-already-signed)

    ;; Record signature
    (map-set multisig-signatures { action-id: action-id, signer: tx-sender }
      { signed-at: stacks-block-height }
    )

    ;; Update signature count
    (map-set multisig-actions action-id
      (merge action
        { signatures-count: (+ (get signatures-count action) u1) }
      )
    )
    (ok true)
  )
)

(define-public (execute-multisig-action (action-id uint))
  (let
    (
      (action (unwrap! (map-get? multisig-actions action-id) err-proposal-not-found))
    )
    (asserts! (not (get is-executed action)) err-proposal-closed)
    (asserts! (>= (get signatures-count action) (var-get multisig-threshold)) err-insufficient-signatures)

    (map-set multisig-actions action-id
      (merge action { is-executed: true })
    )
    (ok true)
  )
)

;; read only functions

(define-read-only (get-tenant (tenant principal))
  (map-get? tenants tenant)
)

(define-read-only (get-landlord (landlord principal))
  (map-get? landlords landlord)
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-dispute (dispute-id uint))
  (map-get? disputes dispute-id)
)

(define-read-only (get-multisig-action (action-id uint))
  (map-get? multisig-actions action-id)
)

(define-read-only (get-multisig-signature (action-id uint) (signer principal))
  (map-get? multisig-signatures { action-id: action-id, signer: signer })
)

(define-read-only (get-total-tenants)
  (ok (var-get total-tenants))
)

(define-read-only (get-multisig-threshold)
  (ok (var-get multisig-threshold))
)

(define-read-only (get-proposal-nonce)
  (ok (var-get proposal-nonce))
)

(define-read-only (get-dispute-nonce)
  (ok (var-get dispute-nonce))
)

(define-read-only (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

(define-read-only (is-tenant-active (tenant principal))
  (match (map-get? tenants tenant)
    tenant-data (ok (get is-active tenant-data))
    (ok false)
  )
)

(define-read-only (is-landlord-active (landlord principal))
  (match (map-get? landlords landlord)
    landlord-data (ok (get is-active landlord-data))
    (ok false)
  )
)
