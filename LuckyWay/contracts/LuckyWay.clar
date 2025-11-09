;; LuckyWay Smart Contract
;; A fortune-based savings vault where depositors earn fortune tickets for jackpot draws

;; Constants
(define-constant vault-master tx-sender)
(define-constant err-unauthorized (err u200))
(define-constant err-low-funds (err u201))
(define-constant err-min-threshold (err u202))
(define-constant err-vault-locked (err u203))
(define-constant err-no-champion (err u204))
(define-constant err-reward-taken (err u205))
(define-constant err-invalid-entry (err u206))
(define-constant err-access-denied (err u207))

;; Minimum stake amount (1 STX)
(define-constant min-stake u1000000)

;; Data Variables
(define-data-var vault-treasury uint u0)
(define-data-var jackpots-paid uint u0)
(define-data-var vault-status bool true)
(define-data-var draw-cycle uint u0)
(define-data-var jackpot-reserve uint u0)

;; Data Maps
(define-map participant-stakes principal uint)
(define-map fortune-tickets principal uint)
(define-map cycle-champions uint principal)
(define-map jackpot-rewards uint uint)
(define-map reward-claims {participant: principal, cycle: uint} bool)

;; Read-only functions
(define-read-only (get-participant-stake (participant principal))
    (default-to u0 (map-get? participant-stakes participant))
)

(define-read-only (get-fortune-tickets (participant principal))
    (default-to u0 (map-get? fortune-tickets participant))
)

(define-read-only (get-vault-treasury)
    (var-get vault-treasury)
)

(define-read-only (get-jackpot-reserve)
    (var-get jackpot-reserve)
)

(define-read-only (get-draw-cycle)
    (var-get draw-cycle)
)

(define-read-only (get-cycle-champion (cycle uint))
    (map-get? cycle-champions cycle)
)

(define-read-only (get-jackpot-reward (cycle uint))
    (default-to u0 (map-get? jackpot-rewards cycle))
)

(define-read-only (is-vault-open)
    (var-get vault-status)
)

(define-read-only (has-claimed-reward (participant principal) (cycle uint))
    (default-to false (map-get? reward-claims {participant: participant, cycle: cycle}))
)

(define-read-only (get-vault-balance)
    (stx-get-balance (as-contract tx-sender))
)

;; Public functions

;; Stake STX and receive fortune tickets
(define-public (stake (value uint))
    (let
        (
            (existing-stake (get-participant-stake tx-sender))
            (new-tickets (/ value min-stake))
            (existing-tickets (get-fortune-tickets tx-sender))
        )
        (asserts! (var-get vault-status) err-vault-locked)
        (asserts! (>= value min-stake) err-min-threshold)
        
        ;; Transfer STX to vault
        (try! (stx-transfer? value tx-sender (as-contract tx-sender)))
        
        ;; Update participant stake
        (map-set participant-stakes tx-sender (+ existing-stake value))
        
        ;; Update fortune tickets (1 ticket per 1 STX)
        (map-set fortune-tickets tx-sender (+ existing-tickets new-tickets))
        
        ;; Update vault treasury
        (var-set vault-treasury (+ (var-get vault-treasury) value))
        
        ;; Add to jackpot reserve (10% of stake)
        (var-set jackpot-reserve (+ (var-get jackpot-reserve) (/ value u10)))
        
        (ok true)
    )
)

;; Unstake STX
(define-public (unstake (value uint))
    (let
        (
            (existing-stake (get-participant-stake tx-sender))
            (tickets-reduction (/ value min-stake))
            (existing-tickets (get-fortune-tickets tx-sender))
        )
        (asserts! (>= existing-stake value) err-low-funds)
        (asserts! (>= value min-stake) err-min-threshold)
        
        ;; Update participant stake
        (map-set participant-stakes tx-sender (- existing-stake value))
        
        ;; Update fortune tickets
        (map-set fortune-tickets tx-sender (- existing-tickets tickets-reduction))
        
        ;; Update vault treasury
        (var-set vault-treasury (- (var-get vault-treasury) value))
        
        ;; Transfer STX back to participant
        (as-contract (stx-transfer? value tx-sender tx-sender))
    )
)

;; Select champion (vault master only)
(define-public (select-champion (champion principal))
    (let
        (
            (cycle (var-get draw-cycle))
            (jackpot (var-get jackpot-reserve))
        )
        (asserts! (is-eq tx-sender vault-master) err-unauthorized)
        (asserts! (> (get-fortune-tickets champion) u0) err-invalid-entry)
        (asserts! (> jackpot u0) err-min-threshold)
        
        ;; Record champion and jackpot
        (map-set cycle-champions cycle champion)
        (map-set jackpot-rewards cycle jackpot)
        
        ;; Increment cycle
        (var-set draw-cycle (+ cycle u1))
        
        ;; Reset jackpot reserve
        (var-set jackpot-reserve u0)
        
        (ok cycle)
    )
)

;; Claim jackpot reward (champion only)
(define-public (claim-jackpot (cycle uint))
    (let
        (
            (champion (unwrap! (get-cycle-champion cycle) err-no-champion))
            (jackpot (get-jackpot-reward cycle))
        )
        (asserts! (is-eq tx-sender champion) err-access-denied)
        (asserts! (not (has-claimed-reward tx-sender cycle)) err-reward-taken)
        (asserts! (> jackpot u0) err-min-threshold)
        
        ;; Mark as claimed
        (map-set reward-claims {participant: tx-sender, cycle: cycle} true)
        
        ;; Update total jackpots paid
        (var-set jackpots-paid (+ (var-get jackpots-paid) jackpot))
        
        ;; Transfer jackpot to champion
        (as-contract (stx-transfer? jackpot tx-sender tx-sender))
    )
)

;; Admin functions

;; Toggle vault status
(define-public (toggle-vault-status)
    (begin
        (asserts! (is-eq tx-sender vault-master) err-unauthorized)
        (var-set vault-status (not (var-get vault-status)))
        (ok true)
    )
)

;; Fund jackpot reserve (vault master only)
(define-public (boost-jackpot (value uint))
    (begin
        (asserts! (is-eq tx-sender vault-master) err-unauthorized)
        (asserts! (> value u0) err-min-threshold)
        
        (try! (stx-transfer? value tx-sender (as-contract tx-sender)))
        (var-set jackpot-reserve (+ (var-get jackpot-reserve) value))
        
        (ok true)
    )
)