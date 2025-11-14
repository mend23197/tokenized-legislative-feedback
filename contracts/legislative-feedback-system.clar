;; Tokenized Citizen Legislative Feedback System
;; A transparent on-chain platform for recording public opinion and policy votes

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-not-authorized (err u103))
(define-constant err-invalid-proposal (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-voting-closed (err u106))
(define-constant err-invalid-status (err u107))
(define-constant err-not-registered (err u108))
(define-constant err-invalid-vote-choice (err u109))
(define-constant err-proposal-active (err u110))
(define-constant err-invalid-period (err u111))
(define-constant err-insufficient-balance (err u112))

;; Proposal status codes
(define-constant status-active u1)
(define-constant status-voting u2)
(define-constant status-closed u3)
(define-constant status-executed u4)
(define-constant status-cancelled u5)

;; Vote choices
(define-constant vote-support u1)
(define-constant vote-oppose u2)
(define-constant vote-abstain u3)

;; Token rewards
(define-constant participation-reward u100)
(define-constant proposal-creation-reward u250)
(define-constant voting-reward u50)

;; Data Variables
(define-data-var proposal-counter uint u0)
(define-data-var total-citizens uint u0)
(define-data-var total-votes-cast uint u0)
(define-data-var total-proposals-created uint u0)
(define-data-var system-active bool true)

;; Data Maps

;; Citizen registry with participation tracking
(define-map citizens
  principal
  {
    token-balance: uint,
    votes-cast: uint,
    proposals-created: uint,
    registered-at: uint,
    is-active: bool,
    last-participation: uint
  }
)

;; Legislative proposals with comprehensive metadata
(define-map proposals
  uint
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    creator: principal,
    created-at: uint,
    voting-start: uint,
    voting-end: uint,
    status: uint,
    votes-support: uint,
    votes-oppose: uint,
    votes-abstain: uint,
    total-participants: uint,
    executed-at: uint,
    category: (string-ascii 50)
  }
)

;; Vote records for transparency
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    choice: uint,
    voting-power: uint,
    feedback: (string-ascii 300),
    timestamp: uint
  }
)

;; Citizen participation history
(define-map participation-history
  { citizen: principal, proposal-id: uint }
  {
    participated: bool,
    participation-type: (string-ascii 20),
    timestamp: uint
  }
)

;; Proposal vote tallies by choice
(define-map vote-tallies
  { proposal-id: uint, choice: uint }
  uint
)

;; Read-only functions

(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals proposal-id))
)

(define-read-only (get-citizen (citizen principal))
  (ok (map-get? citizens citizen))
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

(define-read-only (get-proposal-count)
  (ok (var-get proposal-counter))
)

(define-read-only (get-total-citizens)
  (ok (var-get total-citizens))
)

(define-read-only (get-total-votes)
  (ok (var-get total-votes-cast))
)

(define-read-only (is-citizen-registered (citizen principal))
  (ok (is-some (map-get? citizens citizen)))
)

(define-read-only (has-voted (proposal-id uint) (voter principal))
  (ok (is-some (map-get? votes { proposal-id: proposal-id, voter: voter })))
)

(define-read-only (get-citizen-token-balance (citizen principal))
  (match (map-get? citizens citizen)
    citizen-data (ok (get token-balance citizen-data))
    (err err-not-found)
  )
)

(define-read-only (get-proposal-results (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal-data (ok {
      support: (get votes-support proposal-data),
      oppose: (get votes-oppose proposal-data),
      abstain: (get votes-abstain proposal-data),
      total: (get total-participants proposal-data),
      status: (get status proposal-data)
    })
    (err err-not-found)
  )
)

(define-read-only (get-vote-tally (proposal-id uint) (choice uint))
  (ok (default-to u0 (map-get? vote-tallies { proposal-id: proposal-id, choice: choice })))
)

(define-read-only (get-participation-history (citizen principal) (proposal-id uint))
  (ok (map-get? participation-history { citizen: citizen, proposal-id: proposal-id }))
)

(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal-data (ok (is-eq (get status proposal-data) status-active))
    (err err-not-found)
  )
)

(define-read-only (is-voting-open (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal-data 
      (ok (and 
        (>= stacks-block-height (get voting-start proposal-data))
        (<= stacks-block-height (get voting-end proposal-data))
        (is-eq (get status proposal-data) status-voting)
      ))
    (err err-not-found)
  )
)

(define-read-only (get-system-stats)
  (ok {
    total-proposals: (var-get total-proposals-created),
    total-citizens: (var-get total-citizens),
    total-votes: (var-get total-votes-cast),
    system-active: (var-get system-active)
  })
)

;; Public functions

;; Register a new citizen
(define-public (register-citizen)
  (let ((caller tx-sender))
    (asserts! (var-get system-active) err-invalid-status)
    (asserts! (is-none (map-get? citizens caller)) err-already-exists)
    (map-set citizens caller {
      token-balance: u0,
      votes-cast: u0,
      proposals-created: u0,
      registered-at: stacks-block-height,
      is-active: true,
      last-participation: stacks-block-height
    })
    (var-set total-citizens (+ (var-get total-citizens) u1))
    (ok true)
  )
)

;; Create a new legislative proposal
(define-public (create-proposal 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (voting-duration uint)
  (category (string-ascii 50))
)
  (let 
    (
      (caller tx-sender)
      (proposal-id (+ (var-get proposal-counter) u1))
      (current-time stacks-block-height)
      (voting-start (+ current-time u10))
      (voting-end (+ voting-start voting-duration))
    )
    (asserts! (var-get system-active) err-invalid-status)
    (asserts! (is-some (map-get? citizens caller)) err-not-registered)
    (asserts! (> voting-duration u0) err-invalid-period)
    
    (map-set proposals proposal-id {
      title: title,
      description: description,
      creator: caller,
      created-at: current-time,
      voting-start: voting-start,
      voting-end: voting-end,
      status: status-active,
      votes-support: u0,
      votes-oppose: u0,
      votes-abstain: u0,
      total-participants: u0,
      executed-at: u0,
      category: category
    })
    
    (map-set participation-history 
      { citizen: caller, proposal-id: proposal-id }
      {
        participated: true,
        participation-type: "creator",
        timestamp: current-time
      }
    )
    
    (begin
      (award-tokens caller proposal-creation-reward)
      (increment-citizen-proposals caller)
      (var-set proposal-counter proposal-id)
      (var-set total-proposals-created (+ (var-get total-proposals-created) u1))
      (ok proposal-id)
    )
  )
)

;; Open proposal for voting
(define-public (open-voting (proposal-id uint))
  (let ((caller tx-sender)
        (proposal-opt (map-get? proposals proposal-id)))
    (if (is-some proposal-opt)
      (let ((proposal-data (unwrap-panic proposal-opt)))
        (begin
          (asserts! (is-eq caller (get creator proposal-data)) err-not-authorized)
          (asserts! (is-eq (get status proposal-data) status-active) err-invalid-status)
          (asserts! (>= stacks-block-height (get voting-start proposal-data)) err-invalid-period)
          (map-set proposals proposal-id (merge proposal-data { status: status-voting }))
          (ok true)
        )
      )
      err-not-found
    )
  )
)

;; Cast a vote on a proposal
(define-public (cast-vote 
  (proposal-id uint)
  (choice uint)
  (feedback (string-ascii 300))
)
  (let 
    (
      (caller tx-sender)
      (current-time stacks-block-height)
      (proposal-opt (map-get? proposals proposal-id))
    )
    (asserts! (var-get system-active) err-invalid-status)
    (asserts! (is-some (map-get? citizens caller)) err-not-registered)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: caller })) err-already-voted)
    (asserts! (or (is-eq choice vote-support) (or (is-eq choice vote-oppose) (is-eq choice vote-abstain))) err-invalid-vote-choice)
    (asserts! (is-some proposal-opt) err-not-found)
    
    (let ((proposal-data (unwrap-panic proposal-opt)))
      (begin
        (asserts! (is-eq (get status proposal-data) status-voting) err-voting-closed)
        (asserts! (>= current-time (get voting-start proposal-data)) err-voting-closed)
        (asserts! (<= current-time (get voting-end proposal-data)) err-voting-closed)
        
        (let 
          (
            (voting-power (get-citizen-voting-power caller))
            (updated-proposal (merge proposal-data {
              votes-support: (if (is-eq choice vote-support) (+ (get votes-support proposal-data) voting-power) (get votes-support proposal-data)),
              votes-oppose: (if (is-eq choice vote-oppose) (+ (get votes-oppose proposal-data) voting-power) (get votes-oppose proposal-data)),
              votes-abstain: (if (is-eq choice vote-abstain) (+ (get votes-abstain proposal-data) voting-power) (get votes-abstain proposal-data)),
              total-participants: (+ (get total-participants proposal-data) u1)
            }))
          )
          
          (map-set proposals proposal-id updated-proposal)
          
          (map-set votes 
            { proposal-id: proposal-id, voter: caller }
            {
              choice: choice,
              voting-power: voting-power,
              feedback: feedback,
              timestamp: current-time
            }
          )
          
          (map-set participation-history
            { citizen: caller, proposal-id: proposal-id }
            {
              participated: true,
              participation-type: "voter",
              timestamp: current-time
            }
          )
          
          (award-tokens caller voting-reward)
          (increment-citizen-votes caller)
          (var-set total-votes-cast (+ (var-get total-votes-cast) u1))
          (ok true)
        )
      )
    )
  )
)

;; Close voting on a proposal
(define-public (close-voting (proposal-id uint))
  (let ((caller tx-sender)
        (proposal-opt (map-get? proposals proposal-id)))
    (if (is-some proposal-opt)
      (let ((proposal-data (unwrap-panic proposal-opt)))
        (begin
          (asserts! (is-eq caller (get creator proposal-data)) err-not-authorized)
          (asserts! (is-eq (get status proposal-data) status-voting) err-invalid-status)
          (asserts! (>= stacks-block-height (get voting-end proposal-data)) err-voting-closed)
          (map-set proposals proposal-id (merge proposal-data { status: status-closed }))
          (ok true)
        )
      )
      err-not-found
    )
  )
)

;; Execute proposal based on vote results
(define-public (execute-proposal (proposal-id uint))
  (let ((caller tx-sender)
        (proposal-opt (map-get? proposals proposal-id)))
    (if (is-some proposal-opt)
      (let ((proposal-data (unwrap-panic proposal-opt)))
        (begin
          (asserts! (is-eq caller (get creator proposal-data)) err-not-authorized)
          (asserts! (is-eq (get status proposal-data) status-closed) err-invalid-status)
          (asserts! (> (get votes-support proposal-data) (get votes-oppose proposal-data)) err-invalid-status)
          (map-set proposals proposal-id 
            (merge proposal-data { 
              status: status-executed,
              executed-at: stacks-block-height
            })
          )
          (ok true)
        )
      )
      err-not-found
    )
  )
)

;; Cancel a proposal (owner only)
(define-public (cancel-proposal (proposal-id uint))
  (let ((caller tx-sender)
        (proposal-opt (map-get? proposals proposal-id)))
    (asserts! (is-eq caller contract-owner) err-owner-only)
    (if (is-some proposal-opt)
      (let ((proposal-data (unwrap-panic proposal-opt)))
        (begin
          (asserts! (not (is-eq (get status proposal-data) status-executed)) err-invalid-status)
          (map-set proposals proposal-id (merge proposal-data { status: status-cancelled }))
          (ok true)
        )
      )
      err-not-found
    )
  )
)

;; Deactivate citizen (owner only)
(define-public (deactivate-citizen (citizen principal))
  (let ((caller tx-sender)
        (citizen-opt (map-get? citizens citizen)))
    (asserts! (is-eq caller contract-owner) err-owner-only)
    (if (is-some citizen-opt)
      (let ((citizen-data (unwrap-panic citizen-opt)))
        (begin
          (map-set citizens citizen (merge citizen-data { is-active: false }))
          (ok true)
        )
      )
      err-not-found
    )
  )
)

;; Reactivate citizen (owner only)
(define-public (reactivate-citizen (citizen principal))
  (let ((caller tx-sender)
        (citizen-opt (map-get? citizens citizen)))
    (asserts! (is-eq caller contract-owner) err-owner-only)
    (if (is-some citizen-opt)
      (let ((citizen-data (unwrap-panic citizen-opt)))
        (begin
          (map-set citizens citizen (merge citizen-data { is-active: true }))
          (ok true)
        )
      )
      err-not-found
    )
  )
)

;; Toggle system status (owner only)
(define-public (toggle-system-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set system-active (not (var-get system-active)))
    (ok (var-get system-active))
  )
)

;; Private functions

(define-private (get-citizen-voting-power (citizen principal))
  (match (map-get? citizens citizen)
    citizen-data 
      (let ((base-power u1)
            (token-boost (/ (get token-balance citizen-data) u100)))
        (+ base-power token-boost)
      )
    u1
  )
)

(define-private (award-tokens (citizen principal) (amount uint))
  (match (map-get? citizens citizen)
    citizen-data
      (map-set citizens citizen 
        (merge citizen-data { 
          token-balance: (+ (get token-balance citizen-data) amount),
          last-participation: stacks-block-height
        })
      )
    false
  )
)

(define-private (increment-citizen-votes (citizen principal))
  (match (map-get? citizens citizen)
    citizen-data
      (map-set citizens citizen 
        (merge citizen-data { votes-cast: (+ (get votes-cast citizen-data) u1) })
      )
    false
  )
)

(define-private (increment-citizen-proposals (citizen principal))
  (match (map-get? citizens citizen)
    citizen-data
      (map-set citizens citizen 
        (merge citizen-data { proposals-created: (+ (get proposals-created citizen-data) u1) })
      )
    false
  )
)

