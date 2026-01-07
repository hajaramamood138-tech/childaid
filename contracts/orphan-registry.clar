;; ChildAid - Blockchain Orphan Support Registry
;; A decentralized system for transparent verification and distribution of funding for orphan support

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-not-verified (err u105))
(define-constant err-expired (err u106))
(define-constant err-invalid-guardian (err u107))
(define-constant err-insufficient-funds (err u108))
(define-constant err-child-not-verified (err u109))
(define-constant err-guardian-not-verified (err u110))
(define-constant err-already-linked (err u111))
(define-constant err-invalid-status (err u112))
(define-constant err-emergency-limit-exceeded (err u113))

;; Data Variables
(define-data-var total-children-registered uint u0)
(define-data-var total-guardians-registered uint u0)
(define-data-var total-donations-received uint u0)
(define-data-var total-funds-distributed uint u0)
(define-data-var contract-paused bool false)
(define-data-var monthly-stipend-amount uint u1000000)
(define-data-var emergency-fund-limit uint u5000000)
(define-data-var verification-validity-period uint u5256000)

;; Data Maps
(define-map children
  principal
  {
    child-id: uint,
    name: (string-ascii 100),
    date-of-birth: uint,
    registration-date: uint,
    verified: bool,
    verification-date: uint,
    verification-expiry: uint,
    guardian: (optional principal),
    total-funds-received: uint,
    total-funds-withdrawn: uint,
    available-balance: uint,
    medical-records-hash: (string-ascii 64),
    education-records-hash: (string-ascii 64),
    status: (string-ascii 20),
    emergency-funds-used: uint,
    last-stipend-date: uint
  }
)

(define-map guardians
  principal
  {
    guardian-id: uint,
    name: (string-ascii 100),
    contact-info: (string-ascii 200),
    registration-date: uint,
    verified: bool,
    verification-date: uint,
    verification-expiry: uint,
    total-children-count: uint,
    total-funds-received: uint,
    total-funds-distributed: uint,
    performance-rating: uint,
    credentials-hash: (string-ascii 64),
    active: bool
  }
)

(define-map guardian-children
  { guardian: principal, child: principal }
  {
    linked-date: uint,
    active: bool,
    total-funds-transferred: uint
  }
)

(define-map donations
  { donor: principal, child: principal, donation-id: uint }
  {
    amount: uint,
    timestamp: uint,
    purpose: (string-ascii 100),
    withdrawn: bool,
    withdrawal-date: uint
  }
)

(define-map child-donation-counter
  principal
  uint
)

(define-map verification-records
  { subject: principal, record-id: uint }
  {
    verifier: principal,
    verification-type: (string-ascii 50),
    document-hash: (string-ascii 64),
    timestamp: uint,
    expiry: uint,
    notes: (string-ascii 200)
  }
)

(define-map verification-counter
  principal
  uint
)

;; Private Functions
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-contract-active)
  (not (var-get contract-paused))
)

(define-private (increment-child-counter)
  (begin
    (var-set total-children-registered (+ (var-get total-children-registered) u1))
    (var-get total-children-registered)
  )
)

(define-private (increment-guardian-counter)
  (begin
    (var-set total-guardians-registered (+ (var-get total-guardians-registered) u1))
    (var-get total-guardians-registered)
  )
)

(define-private (get-next-donation-id (child principal))
  (let
    (
      (current-count (default-to u0 (map-get? child-donation-counter child)))
    )
    (begin
      (map-set child-donation-counter child (+ current-count u1))
      current-count
    )
  )
)

(define-private (get-next-verification-id (subject principal))
  (let
    (
      (current-count (default-to u0 (map-get? verification-counter subject)))
    )
    (begin
      (map-set verification-counter subject (+ current-count u1))
      current-count
    )
  )
)

(define-private (is-verification-valid (expiry uint))
  (> expiry stacks-block-height)
)

;; Public Functions - Child Management
(define-public (register-child (child principal) (name (string-ascii 100)) (date-of-birth uint) (medical-hash (string-ascii 64)) (education-hash (string-ascii 64)))
  (let
    (
      (child-id (increment-child-counter))
    )
    (if (is-contract-active)
      (if (is-none (map-get? children child))
        (begin
          (map-set children child {
            child-id: child-id,
            name: name,
            date-of-birth: date-of-birth,
            registration-date: stacks-block-height,
            verified: false,
            verification-date: u0,
            verification-expiry: u0,
            guardian: none,
            total-funds-received: u0,
            total-funds-withdrawn: u0,
            available-balance: u0,
            medical-records-hash: medical-hash,
            education-records-hash: education-hash,
            status: "registered",
            emergency-funds-used: u0,
            last-stipend-date: u0
          })
          (ok child-id)
        )
        err-already-exists
      )
      err-unauthorized
    )
  )
)

(define-public (verify-child (child principal) (document-hash (string-ascii 64)) (notes (string-ascii 200)))
  (let
    (
      (child-data (unwrap! (map-get? children child) err-not-found))
      (verification-id (get-next-verification-id child))
      (expiry-block (+ stacks-block-height (var-get verification-validity-period)))
    )
    (if (is-contract-owner)
      (begin
        (map-set children child (merge child-data {
          verified: true,
          verification-date: stacks-block-height,
          verification-expiry: expiry-block,
          status: "verified"
        }))
        (map-set verification-records { subject: child, record-id: verification-id } {
          verifier: tx-sender,
          verification-type: "child-verification",
          document-hash: document-hash,
          timestamp: stacks-block-height,
          expiry: expiry-block,
          notes: notes
        })
        (ok true)
      )
      err-owner-only
    )
  )
)

(define-public (update-child-status (child principal) (new-status (string-ascii 20)) (medical-hash (string-ascii 64)) (education-hash (string-ascii 64)))
  (let
    (
      (child-data (unwrap! (map-get? children child) err-not-found))
    )
    (if (is-contract-owner)
      (begin
        (map-set children child (merge child-data {
          status: new-status,
          medical-records-hash: medical-hash,
          education-records-hash: education-hash
        }))
        (ok true)
      )
      err-owner-only
    )
  )
)

;; Public Functions - Guardian Management
(define-public (register-guardian (guardian principal) (name (string-ascii 100)) (contact-info (string-ascii 200)) (credentials-hash (string-ascii 64)))
  (let
    (
      (guardian-id (increment-guardian-counter))
    )
    (if (is-contract-active)
      (if (is-none (map-get? guardians guardian))
        (begin
          (map-set guardians guardian {
            guardian-id: guardian-id,
            name: name,
            contact-info: contact-info,
            registration-date: stacks-block-height,
            verified: false,
            verification-date: u0,
            verification-expiry: u0,
            total-children-count: u0,
            total-funds-received: u0,
            total-funds-distributed: u0,
            performance-rating: u100,
            credentials-hash: credentials-hash,
            active: true
          })
          (ok guardian-id)
        )
        err-already-exists
      )
      err-unauthorized
    )
  )
)

(define-public (verify-guardian (guardian principal) (document-hash (string-ascii 64)) (notes (string-ascii 200)))
  (let
    (
      (guardian-data (unwrap! (map-get? guardians guardian) err-not-found))
      (verification-id (get-next-verification-id guardian))
      (expiry-block (+ stacks-block-height (var-get verification-validity-period)))
    )
    (if (is-contract-owner)
      (begin
        (map-set guardians guardian (merge guardian-data {
          verified: true,
          verification-date: stacks-block-height,
          verification-expiry: expiry-block
        }))
        (map-set verification-records { subject: guardian, record-id: verification-id } {
          verifier: tx-sender,
          verification-type: "guardian-verification",
          document-hash: document-hash,
          timestamp: stacks-block-height,
          expiry: expiry-block,
          notes: notes
        })
        (ok true)
      )
      err-owner-only
    )
  )
)

(define-public (link-guardian-to-child (guardian principal) (child principal))
  (let
    (
      (child-data (unwrap! (map-get? children child) err-not-found))
      (guardian-data (unwrap! (map-get? guardians guardian) err-not-found))
    )
    (if (is-contract-owner)
      (if (and (get verified child-data) (get verified guardian-data))
        (if (is-none (map-get? guardian-children { guardian: guardian, child: child }))
          (begin
            (map-set children child (merge child-data { guardian: (some guardian) }))
            (map-set guardians guardian (merge guardian-data { 
              total-children-count: (+ (get total-children-count guardian-data) u1) 
            }))
            (map-set guardian-children { guardian: guardian, child: child } {
              linked-date: stacks-block-height,
              active: true,
              total-funds-transferred: u0
            })
            (ok true)
          )
          err-already-linked
        )
        err-not-verified
      )
      err-owner-only
    )
  )
)

(define-public (revoke-guardian (guardian principal))
  (let
    (
      (guardian-data (unwrap! (map-get? guardians guardian) err-not-found))
    )
    (if (is-contract-owner)
      (begin
        (map-set guardians guardian (merge guardian-data {
          verified: false,
          active: false
        }))
        (ok true)
      )
      err-owner-only
    )
  )
)

;; Public Functions - Donation and Fund Distribution
(define-public (donate-to-child (child principal) (amount uint) (purpose (string-ascii 100)))
  (let
    (
      (child-data (unwrap! (map-get? children child) err-not-found))
      (donation-id (get-next-donation-id child))
    )
    (if (is-contract-active)
      (if (and (get verified child-data) (> amount u0))
        (begin
          (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
          (map-set children child (merge child-data {
            total-funds-received: (+ (get total-funds-received child-data) amount),
            available-balance: (+ (get available-balance child-data) amount)
          }))
          (map-set donations { donor: tx-sender, child: child, donation-id: donation-id } {
            amount: amount,
            timestamp: stacks-block-height,
            purpose: purpose,
            withdrawn: false,
            withdrawal-date: u0
          })
          (var-set total-donations-received (+ (var-get total-donations-received) amount))
          (ok donation-id)
        )
        err-child-not-verified
      )
      err-unauthorized
    )
  )
)

(define-public (distribute-monthly-stipend (child principal))
  (let
    (
      (child-data (unwrap! (map-get? children child) err-not-found))
      (guardian-principal (unwrap! (get guardian child-data) err-invalid-guardian))
      (guardian-data (unwrap! (map-get? guardians guardian-principal) err-not-found))
      (stipend-amount (var-get monthly-stipend-amount))
      (blocks-in-month u4320)
    )
    (if (is-contract-active)
      (if (and 
            (get verified child-data) 
            (get verified guardian-data)
            (>= (get available-balance child-data) stipend-amount)
            (or 
              (is-eq (get last-stipend-date child-data) u0)
              (>= (- stacks-block-height (get last-stipend-date child-data)) blocks-in-month)
            )
          )
        (begin
          (try! (as-contract (stx-transfer? stipend-amount tx-sender guardian-principal)))
          (map-set children child (merge child-data {
            total-funds-withdrawn: (+ (get total-funds-withdrawn child-data) stipend-amount),
            available-balance: (- (get available-balance child-data) stipend-amount),
            last-stipend-date: stacks-block-height
          }))
          (map-set guardians guardian-principal (merge guardian-data {
            total-funds-received: (+ (get total-funds-received guardian-data) stipend-amount),
            total-funds-distributed: (+ (get total-funds-distributed guardian-data) stipend-amount)
          }))
          (map-set guardian-children { guardian: guardian-principal, child: child } 
            (merge (unwrap! (map-get? guardian-children { guardian: guardian-principal, child: child }) err-not-found) {
              total-funds-transferred: (+ 
                (get total-funds-transferred (unwrap! (map-get? guardian-children { guardian: guardian-principal, child: child }) err-not-found))
                stipend-amount
              )
            })
          )
          (var-set total-funds-distributed (+ (var-get total-funds-distributed) stipend-amount))
          (ok stipend-amount)
        )
        err-insufficient-funds
      )
      err-unauthorized
    )
  )
)

(define-public (request-emergency-funds (child principal) (amount uint) (reason (string-ascii 100)))
  (let
    (
      (child-data (unwrap! (map-get? children child) err-not-found))
      (guardian-principal (unwrap! (get guardian child-data) err-invalid-guardian))
      (guardian-data (unwrap! (map-get? guardians guardian-principal) err-not-found))
      (emergency-limit (var-get emergency-fund-limit))
    )
    (if (is-eq tx-sender guardian-principal)
      (if (and
            (get verified child-data)
            (get verified guardian-data)
            (>= (get available-balance child-data) amount)
            (<= (+ (get emergency-funds-used child-data) amount) emergency-limit)
          )
        (begin
          (try! (as-contract (stx-transfer? amount tx-sender guardian-principal)))
          (map-set children child (merge child-data {
            total-funds-withdrawn: (+ (get total-funds-withdrawn child-data) amount),
            available-balance: (- (get available-balance child-data) amount),
            emergency-funds-used: (+ (get emergency-funds-used child-data) amount)
          }))
          (map-set guardians guardian-principal (merge guardian-data {
            total-funds-received: (+ (get total-funds-received guardian-data) amount)
          }))
          (ok amount)
        )
        err-emergency-limit-exceeded
      )
      err-unauthorized
    )
  )
)

;; Read-Only Functions
(define-read-only (get-child-info (child principal))
  (ok (unwrap! (map-get? children child) err-not-found))
)

(define-read-only (get-guardian-info (guardian principal))
  (ok (unwrap! (map-get? guardians guardian) err-not-found))
)

(define-read-only (get-donation-record (donor principal) (child principal) (donation-id uint))
  (ok (unwrap! (map-get? donations { donor: donor, child: child, donation-id: donation-id }) err-not-found))
)

(define-read-only (get-guardian-child-link (guardian principal) (child principal))
  (ok (unwrap! (map-get? guardian-children { guardian: guardian, child: child }) err-not-found))
)

(define-read-only (get-verification-record (subject principal) (record-id uint))
  (ok (unwrap! (map-get? verification-records { subject: subject, record-id: record-id }) err-not-found))
)

(define-read-only (is-child-verified (child principal))
  (match (map-get? children child)
    child-data (ok (and 
                      (get verified child-data) 
                      (is-verification-valid (get verification-expiry child-data))
                   ))
    err-not-found
  )
)

(define-read-only (is-guardian-verified (guardian principal))
  (match (map-get? guardians guardian)
    guardian-data (ok (and 
                        (get verified guardian-data) 
                        (get active guardian-data)
                        (is-verification-valid (get verification-expiry guardian-data))
                      ))
    err-not-found
  )
)

(define-read-only (get-total-children-registered)
  (ok (var-get total-children-registered))
)

(define-read-only (get-total-guardians-registered)
  (ok (var-get total-guardians-registered))
)

(define-read-only (get-total-donations-received)
  (ok (var-get total-donations-received))
)

(define-read-only (get-total-funds-distributed)
  (ok (var-get total-funds-distributed))
)

(define-read-only (get-contract-status)
  (ok {
    paused: (var-get contract-paused),
    total-children: (var-get total-children-registered),
    total-guardians: (var-get total-guardians-registered),
    total-donations: (var-get total-donations-received),
    total-distributed: (var-get total-funds-distributed),
    monthly-stipend: (var-get monthly-stipend-amount),
    emergency-limit: (var-get emergency-fund-limit)
  })
)

;; Admin Functions
(define-public (set-monthly-stipend (amount uint))
  (if (is-contract-owner)
    (begin
      (var-set monthly-stipend-amount amount)
      (ok true)
    )
    err-owner-only
  )
)

(define-public (set-emergency-fund-limit (amount uint))
  (if (is-contract-owner)
    (begin
      (var-set emergency-fund-limit amount)
      (ok true)
    )
    err-owner-only
  )
)

(define-public (set-verification-validity-period (blocks uint))
  (if (is-contract-owner)
    (begin
      (var-set verification-validity-period blocks)
      (ok true)
    )
    err-owner-only
  )
)

(define-public (pause-contract)
  (if (is-contract-owner)
    (begin
      (var-set contract-paused true)
      (ok true)
    )
    err-owner-only
  )
)

(define-public (resume-contract)
  (if (is-contract-owner)
    (begin
      (var-set contract-paused false)
      (ok true)
    )
    err-owner-only
  )
)

;; title: orphan-registry
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

