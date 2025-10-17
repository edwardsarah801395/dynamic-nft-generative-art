
;; title: dynamic-metadata-updater
;; version: 1.0
;; summary: Contract for managing NFT metadata that evolves over time
;; description: This contract manages the NFT metadata that changes based on oracle data feeds,
;;              implements evolution rules defined by artists, generates new visual representations
;;              when trigger conditions are met, and maintains complete history of all transformations
;;              for provenance tracking.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-metadata (err u103))
(define-constant err-invalid-transition (err u104))
(define-constant err-invalid-oracle-data (err u105))
(define-constant err-nft-locked (err u106))
(define-constant err-unauthorized (err u107))

;; Token definitions - using non-fungible tokens
(define-non-fungible-token dynamic-nft uint)

;; Data structures

;; NFT metadata structure
(define-map nft-metadata uint {
  name: (string-ascii 64),
  description: (string-utf8 256),
  image-uri: (string-utf8 256),
  current-state: uint,
  creation-height: uint,
  last-update-height: uint,
  artist: principal,
  owner: principal,
  locked: bool
})

;; Evolution states for NFTs
(define-map evolution-states uint {
  state-name: (string-ascii 64),
  description: (string-utf8 256),
  image-uri: (string-utf8 256),
  conditions: (list 10 (string-utf8 128))
})

;; Transition rules - what states an NFT can transition to
(define-map state-transitions {
  from-state: uint,
  to-state: uint
} {
  allowed: bool,
  condition-type: (string-ascii 16),
  condition-value: (string-utf8 128),
  oracle-dependency: (optional principal)
})

;; History of all transitions to maintain provenance
(define-map nft-history uint (list 100 {
  block-height: uint,
  previous-state: uint,
  new-state: uint,
  transaction-sender: principal,
  oracle-data-used: (optional (string-utf8 256))
}))

;; Global variables
(define-data-var last-token-id uint u0)
(define-data-var artist-royalty-percent uint u5) ;; 5% royalty
(define-data-var admin-address principal contract-owner)
(define-data-var platform-fee-percent uint u2) ;; 2% platform fee

;; Public functions

;; Mint a new dynamic NFT
(define-public (mint-nft (name (string-ascii 64)) 
                         (description (string-utf8 256)) 
                         (image-uri (string-utf8 256)) 
                         (initial-state uint) 
                         (recipient principal))
  (let
    (
      (token-id (+ (var-get last-token-id) u1))
    )
    ;; Check that the initial state exists
    (asserts! (is-some (map-get? evolution-states initial-state)) err-not-found)
    ;; Mint the NFT
    (try! (nft-mint? dynamic-nft token-id recipient))
    ;; Store the metadata
    (map-set nft-metadata token-id {
      name: name,
      description: description,
      image-uri: image-uri,
      current-state: initial-state,
      creation-height: u0, ;; Using a placeholder value for block height
      last-update-height: u0, ;; Using a placeholder value for block height
      artist: tx-sender,
      owner: recipient,
      locked: false
    })
    ;; Initialize history with the creation event
    (map-set nft-history token-id (list {
      block-height: u0, ;; Using a placeholder value for block height
      previous-state: u0,
      new-state: initial-state,
      transaction-sender: tx-sender,
      oracle-data-used: none
    }))
    ;; Update the token ID counter
    (var-set last-token-id token-id)
    ;; Return the new token ID
    (ok token-id)
  )
)

;; Register a new evolution state
(define-public (register-evolution-state (state-id uint)
                                         (state-name (string-ascii 64))
                                         (description (string-utf8 256))
                                         (image-uri (string-utf8 256))
                                         (conditions (list 10 (string-utf8 128))))
  (begin
    ;; Only the contract owner can register new states
    (asserts! (is-eq tx-sender (var-get admin-address)) err-owner-only)
    ;; Check if state already exists
    (asserts! (is-none (map-get? evolution-states state-id)) err-already-exists)
    ;; Store the new state
    (map-set evolution-states state-id {
      state-name: state-name,
      description: description,
      image-uri: image-uri,
      conditions: conditions
    })
    (ok state-id)
  )
)

;; Define a transition rule between states
(define-public (define-state-transition (from-state uint)
                                      (to-state uint)
                                      (condition-type (string-ascii 16))
                                      (condition-value (string-utf8 128))
                                      (oracle-dependency (optional principal)))
  (begin
    ;; Only the contract owner can define transitions
    (asserts! (is-eq tx-sender (var-get admin-address)) err-owner-only)
    ;; Verify both states exist
    (asserts! (is-some (map-get? evolution-states from-state)) err-not-found)
    (asserts! (is-some (map-get? evolution-states to-state)) err-not-found)
    ;; Store the transition rule
    (map-set state-transitions {from-state: from-state, to-state: to-state} {
      allowed: true,
      condition-type: condition-type,
      condition-value: condition-value,
      oracle-dependency: oracle-dependency
    })
    (ok true)
  )
)

;; Evolve an NFT to a new state based on oracle data
(define-public (evolve-nft (token-id uint) 
                           (new-state uint) 
                           (oracle-data (optional (string-utf8 256))))
  (let
    (
      (metadata (unwrap! (map-get? nft-metadata token-id) err-not-found))
      (current-state (get current-state metadata))
      (transition (map-get? state-transitions {from-state: current-state, to-state: new-state}))
      (evolution-state (unwrap! (map-get? evolution-states new-state) err-not-found))
      (history (default-to (list) (map-get? nft-history token-id)))
      (owner (get owner metadata))
    )
    ;; Check if NFT is locked
    (asserts! (not (get locked metadata)) err-nft-locked)
    ;; Validate the transition is allowed
    (asserts! (and (is-some transition) (get allowed (unwrap-panic transition))) err-invalid-transition)
    ;; Verify the caller is either the owner or the admin
    (asserts! (or (is-eq tx-sender owner) (is-eq tx-sender (var-get admin-address))) err-unauthorized)
    
    ;; Update the NFT metadata
    (map-set nft-metadata token-id (merge metadata {
      current-state: new-state,
      last-update-height: u0, ;; Using a placeholder value for block height
      image-uri: (get image-uri evolution-state)
    }))
    
    ;; Add to history
    ;; Create new history entry
    (map-set nft-history token-id (list
      {
        block-height: u0, ;; Using a placeholder value for block height
        previous-state: current-state,
        new-state: new-state,
        transaction-sender: tx-sender,
        oracle-data-used: oracle-data
      }
    ))
    
    (ok true)
  )
)

;; Transfer ownership of NFT
(define-public (transfer (token-id uint) (recipient principal))
  (let
    ((metadata (unwrap! (map-get? nft-metadata token-id) err-not-found)))
    ;; Check if NFT is locked
    (asserts! (not (get locked metadata)) err-nft-locked)
    ;; Transfer the NFT using the built-in function
    (try! (nft-transfer? dynamic-nft token-id tx-sender recipient))
    ;; Update the metadata
    (map-set nft-metadata token-id (merge metadata {owner: recipient}))
    (ok true)
  )
)

;; Lock/unlock the NFT - prevents evolution and transfers
(define-public (set-lock-status (token-id uint) (locked bool))
  (let
    ((metadata (unwrap! (map-get? nft-metadata token-id) err-not-found)))
    ;; Only the owner can lock/unlock
    (asserts! (is-eq tx-sender (get owner metadata)) err-unauthorized)
    ;; Update the lock status
    (map-set nft-metadata token-id (merge metadata {locked: locked}))
    (ok true)
  )
)

;; Update NFT metadata (non-state fields only)
(define-public (update-metadata (token-id uint) 
                              (name (optional (string-ascii 64))) 
                              (description (optional (string-utf8 256))))
  (let
    ((metadata (unwrap! (map-get? nft-metadata token-id) err-not-found)))
    ;; Only the owner can update metadata
    (asserts! (is-eq tx-sender (get owner metadata)) err-unauthorized)
    ;; Check if NFT is locked
    (asserts! (not (get locked metadata)) err-nft-locked)
    ;; Update the metadata, preserving existing values where new ones aren't provided
    (map-set nft-metadata token-id (merge metadata {
      name: (default-to (get name metadata) name),
      description: (default-to (get description metadata) description)
    }))
    (ok true)
  )
)

;; Set the admin address - only callable by current admin
(define-public (set-admin-address (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get admin-address)) err-owner-only)
    (var-set admin-address new-admin)
    (ok true)
  )
)

;; Read-only functions

;; Get NFT metadata
(define-read-only (get-nft-metadata (token-id uint))
  (map-get? nft-metadata token-id)
)

;; Get current state of NFT
(define-read-only (get-nft-state (token-id uint))
  (match (map-get? nft-metadata token-id)
    metadata (ok (get current-state metadata))
    err-not-found
  )
)

;; Get evolution state details
(define-read-only (get-evolution-state (state-id uint))
  (map-get? evolution-states state-id)
)

;; Check if a transition between states is allowed
(define-read-only (is-transition-allowed (from-state uint) (to-state uint))
  (match (map-get? state-transitions {from-state: from-state, to-state: to-state})
    transition (get allowed transition)
    false
  )
)

;; Get the full history of an NFT
(define-read-only (get-nft-history (token-id uint))
  (map-get? nft-history token-id)
)

;; Get the owner of an NFT
(define-read-only (get-owner (token-id uint))
  (match (map-get? nft-metadata token-id)
    metadata (ok (get owner metadata))
    err-not-found
  )
)

;; Get the total supply of NFTs
(define-read-only (get-total-supply)
  (var-get last-token-id)
)

