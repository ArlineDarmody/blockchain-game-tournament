;; tournament-organizer
;; Decentralized esports tournament platform

;; Constants
(define-constant err-unauthorized (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-not-registered (err u103))
(define-constant err-tournament-full (err u104))
(define-constant err-tournament-started (err u105))
(define-constant err-tournament-not-started (err u106))
(define-constant err-invalid-entry-fee (err u107))
(define-constant err-invalid-prize (err u108))
(define-constant err-match-not-found (err u109))
(define-constant err-not-participant (err u110))

(define-data-var tournament-id-nonce uint u0)
(define-data-var match-id-nonce uint u0)

;; Tournament status
(define-constant status-open u1)
(define-constant status-started u2)
(define-constant status-completed u3)
(define-constant status-cancelled u4)

;; Tournaments
(define-map tournaments
  { tournament-id: uint }
  {
    organizer: principal,
    name: (string-ascii 100),
    game: (string-ascii 50),
    max-players: uint,
    entry-fee: uint,
    prize-pool: uint,
    status: uint,
    player-count: uint,
    created-at: uint
  }
)

;; Player registrations
(define-map registrations
  { tournament-id: uint, player: principal }
  { registered-at: uint, paid-fee: uint }
)

;; Matches
(define-map matches
  { match-id: uint }
  {
    tournament-id: uint,
    player1: principal,
    player2: principal,
    winner: (optional principal),
    round: uint,
    completed: bool,
    created-at: uint
  }
)

;; Leaderboard
(define-map leaderboard
  { tournament-id: uint, player: principal }
  { wins: uint, losses: uint, rank: uint }
)

;; Private helpers
(define-private (is-registered (tournament-id uint) (player principal))
  (is-some (map-get? registrations { tournament-id: tournament-id, player: player }))
)

;; Public: create tournament
(define-public (create-tournament
  (name (string-ascii 100))
  (game (string-ascii 50))
  (max-players uint)
  (entry-fee uint)
  (initial-prize uint))
  (let (
    (tournament-id (+ (var-get tournament-id-nonce) u1))
  )
    (asserts! (> max-players u1) err-invalid-entry-fee)
    (map-set tournaments { tournament-id: tournament-id }
      {
        organizer: tx-sender,
        name: name,
        game: game,
        max-players: max-players,
        entry-fee: entry-fee,
        prize-pool: initial-prize,
        status: status-open,
        player-count: u0,
        created-at: stacks-block-height
      }
    )
    (var-set tournament-id-nonce tournament-id)
    (ok tournament-id)
  )
)

;; Public: register for tournament
(define-public (register (tournament-id uint))
  (let (
    (tournament (unwrap! (map-get? tournaments { tournament-id: tournament-id }) err-not-found))
    (player tx-sender)
  )
    (asserts! (not (is-registered tournament-id player)) err-already-registered)
    (asserts! (is-eq (get status tournament) status-open) err-tournament-started)
    (asserts! (< (get player-count tournament) (get max-players tournament)) err-tournament-full)
    (map-set registrations { tournament-id: tournament-id, player: player }
      { registered-at: stacks-block-height, paid-fee: (get entry-fee tournament) }
    )
    (map-set leaderboard { tournament-id: tournament-id, player: player }
      { wins: u0, losses: u0, rank: u0 }
    )
    (map-set tournaments { tournament-id: tournament-id }
      (merge tournament {
        player-count: (+ (get player-count tournament) u1),
        prize-pool: (+ (get prize-pool tournament) (get entry-fee tournament))
      })
    )
    (ok true)
  )
)

;; Public: start tournament
(define-public (start-tournament (tournament-id uint))
  (let (
    (tournament (unwrap! (map-get? tournaments { tournament-id: tournament-id }) err-not-found))
  )
    (asserts! (is-eq (get organizer tournament) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status tournament) status-open) err-tournament-started)
    (asserts! (>= (get player-count tournament) u2) err-tournament-not-started)
    (map-set tournaments { tournament-id: tournament-id }
      (merge tournament { status: status-started })
    )
    (ok true)
  )
)

;; Public: create match
(define-public (create-match
  (tournament-id uint)
  (player1 principal)
  (player2 principal)
  (round uint))
  (let (
    (tournament (unwrap! (map-get? tournaments { tournament-id: tournament-id }) err-not-found))
    (match-id (+ (var-get match-id-nonce) u1))
  )
    (asserts! (is-eq (get organizer tournament) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status tournament) status-started) err-tournament-not-started)
    (asserts! (is-registered tournament-id player1) err-not-registered)
    (asserts! (is-registered tournament-id player2) err-not-registered)
    (map-set matches { match-id: match-id }
      {
        tournament-id: tournament-id,
        player1: player1,
        player2: player2,
        winner: none,
        round: round,
        completed: false,
        created-at: stacks-block-height
      }
    )
    (var-set match-id-nonce match-id)
    (ok match-id)
  )
)

;; Public: report match result
(define-public (report-result (match-id uint) (winner principal))
  (let (
    (match-data (unwrap! (map-get? matches { match-id: match-id }) err-match-not-found))
    (tournament-id (get tournament-id match-data))
  )
    (asserts!
      (or
        (is-eq winner (get player1 match-data))
        (is-eq winner (get player2 match-data))
      )
      err-not-participant
    )
    (asserts! (not (get completed match-data)) err-unauthorized)
    (let (
      (loser (if (is-eq winner (get player1 match-data))
        (get player2 match-data)
        (get player1 match-data)
      ))
      (winner-stats (unwrap! (map-get? leaderboard { tournament-id: tournament-id, player: winner }) err-not-found))
      (loser-stats (unwrap! (map-get? leaderboard { tournament-id: tournament-id, player: loser }) err-not-found))
    )
      (map-set matches { match-id: match-id }
        (merge match-data { winner: (some winner), completed: true })
      )
      (map-set leaderboard { tournament-id: tournament-id, player: winner }
        (merge winner-stats { wins: (+ (get wins winner-stats) u1) })
      )
      (map-set leaderboard { tournament-id: tournament-id, player: loser }
        (merge loser-stats { losses: (+ (get losses loser-stats) u1) })
      )
      (ok true)
    )
  )
)

;; Public: complete tournament
(define-public (complete-tournament (tournament-id uint))
  (let (
    (tournament (unwrap! (map-get? tournaments { tournament-id: tournament-id }) err-not-found))
  )
    (asserts! (is-eq (get organizer tournament) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status tournament) status-started) err-tournament-not-started)
    (map-set tournaments { tournament-id: tournament-id }
      (merge tournament { status: status-completed })
    )
    (ok true)
  )
)

;; Read-only: get tournament
(define-read-only (get-tournament (tournament-id uint))
  (ok (map-get? tournaments { tournament-id: tournament-id }))
)

;; Read-only: get registration
(define-read-only (get-registration (tournament-id uint) (player principal))
  (ok (map-get? registrations { tournament-id: tournament-id, player: player }))
)

;; Read-only: get match
(define-read-only (get-match (match-id uint))
  (ok (map-get? matches { match-id: match-id }))
)

;; Read-only: get leaderboard entry
(define-read-only (get-player-stats (tournament-id uint) (player principal))
  (ok (map-get? leaderboard { tournament-id: tournament-id, player: player }))
)

;; Read-only: check if registered
(define-read-only (is-player-registered (tournament-id uint) (player principal))
  (ok (is-registered tournament-id player))
)

