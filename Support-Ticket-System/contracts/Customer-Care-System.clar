;; Customer Service Automation Smart Contract
;; This contract manages customer support tickets, agent assignments, and service level tracking

;; Error constants
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-TICKET-NOT-FOUND (err u101))
(define-constant ERR-INVALID-STATUS (err u102))
(define-constant ERR-TICKET-ALREADY-CLOSED (err u103))
(define-constant ERR-AGENT-NOT-FOUND (err u104))
(define-constant ERR-INVALID-PRIORITY (err u105))
(define-constant ERR-TICKET-ALREADY-ASSIGNED (err u106))
(define-constant ERR-INVALID-RATING (err u107))
(define-constant ERR-TICKET-NOT-CLOSED (err u108))
(define-constant ERR-ALREADY-RATED (err u109))
(define-constant ERR-INVALID-ESCALATION (err u110))
(define-constant ERR-TICKET-NOT-ASSIGNED (err u111))
(define-constant ERR-NO-RESPONSE-YET (err u112))
(define-constant ERR-INVALID-RESPONSE-INDEX (err u113))
(define-constant ERR-INVALID-INPUT (err u114))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Status constants
(define-constant STATUS-OPEN u1)
(define-constant STATUS-IN-PROGRESS u2)
(define-constant STATUS-RESOLVED u3)
(define-constant STATUS-CLOSED u4)

;; Priority constants
(define-constant PRIORITY-LOW u1)
(define-constant PRIORITY-MEDIUM u2)
(define-constant PRIORITY-HIGH u3)
(define-constant PRIORITY-CRITICAL u4)

;; Data variables
(define-data-var ticket-counter uint u0)
(define-data-var agent-counter uint u0)
(define-data-var knowledge-base-counter uint u0)

;; Data maps
(define-map tickets
    uint
    {
        customer: principal,
        agent: (optional principal),
        title: (string-ascii 100),
        description: (string-ascii 500),
        status: uint,
        priority: uint,
        created-at: uint,
        updated-at: uint,
        resolved-at: (optional uint),
        rating: (optional uint)
    }
)

(define-map agents
    principal
    {
        agent-id: uint,
        name: (string-ascii 50),
        active: bool,
        tickets-handled: uint,
        average-rating: uint,
        total-ratings: uint
    }
)

(define-map customer-tickets
    principal
    (list 100 uint)
)

(define-map agent-tickets
    principal
    (list 100 uint)
)

(define-map ticket-responses
    uint
    (list 50 {
        responder: principal,
        message: (string-ascii 500),
        timestamp: uint,
        is-agent: bool
    })
)

(define-map escalations
    uint
    {
        ticket-id: uint,
        escalated-by: principal,
        reason: (string-ascii 300),
        escalated-at: uint,
        resolved: bool,
        resolved-at: (optional uint)
    }
)

(define-map knowledge-base
    uint
    {
        article-id: uint,
        title: (string-ascii 100),
        content: (string-ascii 1000),
        category: (string-ascii 50),
        created-by: principal,
        created-at: uint,
        views: uint,
        helpful-count: uint
    }
)

(define-map ticket-sla
    uint
    {
        response-deadline: uint,
        resolution-deadline: uint,
        first-response-time: (optional uint),
        sla-breached: bool
    }
)

;; Read-only functions
(define-read-only (get-ticket (ticket-id uint))
    (map-get? tickets ticket-id)
)

(define-read-only (get-agent (agent-principal principal))
    (map-get? agents agent-principal)
)

(define-read-only (get-customer-tickets (customer principal))
    (default-to (list) (map-get? customer-tickets customer))
)

(define-read-only (get-agent-tickets (agent principal))
    (default-to (list) (map-get? agent-tickets agent))
)

(define-read-only (get-ticket-counter)
    (var-get ticket-counter)
)

(define-read-only (is-agent (principal-address principal))
    (is-some (map-get? agents principal-address))
)

(define-read-only (is-contract-owner (caller principal))
    (is-eq caller CONTRACT-OWNER)
)

(define-read-only (get-ticket-responses (ticket-id uint))
    (default-to (list) (map-get? ticket-responses ticket-id))
)

(define-read-only (get-escalation (ticket-id uint))
    (map-get? escalations ticket-id)
)

(define-read-only (get-knowledge-article (article-id uint))
    (map-get? knowledge-base article-id)
)

(define-read-only (get-ticket-sla (ticket-id uint))
    (map-get? ticket-sla ticket-id)
)

(define-read-only (get-knowledge-base-counter)
    (var-get knowledge-base-counter)
)

;; Private functions
(define-private (is-valid-status (status uint))
    (or (is-eq status STATUS-OPEN)
        (or (is-eq status STATUS-IN-PROGRESS)
            (or (is-eq status STATUS-RESOLVED)
                (is-eq status STATUS-CLOSED))))
)

(define-private (is-valid-priority (priority uint))
    (or (is-eq priority PRIORITY-LOW)
        (or (is-eq priority PRIORITY-MEDIUM)
            (or (is-eq priority PRIORITY-HIGH)
                (is-eq priority PRIORITY-CRITICAL))))
)

(define-private (is-valid-string (input (string-ascii 1000)))
    (> (len input) u0)
)

(define-private (is-valid-name (name (string-ascii 50)))
    (and (> (len name) u0) (<= (len name) u50))
)

(define-private (is-valid-title (title (string-ascii 100)))
    (and (> (len title) u0) (<= (len title) u100))
)

(define-private (is-valid-description (description (string-ascii 500)))
    (and (> (len description) u0) (<= (len description) u500))
)

(define-private (is-valid-reason (reason (string-ascii 300)))
    (and (> (len reason) u0) (<= (len reason) u300))
)

(define-private (is-valid-message (message (string-ascii 500)))
    (and (> (len message) u0) (<= (len message) u500))
)

(define-private (is-valid-content (content (string-ascii 1000)))
    (and (> (len content) u0) (<= (len content) u1000))
)

(define-private (is-valid-category (category (string-ascii 50)))
    (and (> (len category) u0) (<= (len category) u50))
)

(define-private (add-ticket-to-customer (customer principal) (ticket-id uint))
    (let ((current-tickets (get-customer-tickets customer)))
        (map-set customer-tickets customer (unwrap-panic (as-max-len? (append current-tickets ticket-id) u100)))
    )
)

(define-private (add-ticket-to-agent (agent principal) (ticket-id uint))
    (let ((current-tickets (get-agent-tickets agent)))
        (map-set agent-tickets agent (unwrap-panic (as-max-len? (append current-tickets ticket-id) u100)))
    )
)

(define-private (calculate-sla-deadlines (priority uint))
    (if (is-eq priority PRIORITY-CRITICAL)
        {response: u6, resolution: u24}
        (if (is-eq priority PRIORITY-HIGH)
            {response: u12, resolution: u48}
            (if (is-eq priority PRIORITY-MEDIUM)
                {response: u24, resolution: u72}
                {response: u48, resolution: u120}
            )
        )
    )
)

;; Public functions
(define-public (register-agent (name (string-ascii 50)))
    (begin
        (asserts! (is-contract-owner tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-name name) ERR-INVALID-INPUT)
        (let ((new-agent-id (+ (var-get agent-counter) u1)))
            (map-set agents tx-sender {
                agent-id: new-agent-id,
                name: name,
                active: true,
                tickets-handled: u0,
                average-rating: u0,
                total-ratings: u0
            })
            (var-set agent-counter new-agent-id)
            (ok new-agent-id)
        )
    )
)

(define-public (create-ticket (title (string-ascii 100)) (description (string-ascii 500)) (priority uint))
    (begin
        (asserts! (is-valid-title title) ERR-INVALID-INPUT)
        (asserts! (is-valid-description description) ERR-INVALID-INPUT)
        (asserts! (is-valid-priority priority) ERR-INVALID-PRIORITY)
        (let ((new-ticket-id (+ (var-get ticket-counter) u1))
              (sla-deadlines (calculate-sla-deadlines priority)))
            (map-set tickets new-ticket-id {
                customer: tx-sender,
                agent: none,
                title: title,
                description: description,
                status: STATUS-OPEN,
                priority: priority,
                created-at: block-height,
                updated-at: block-height,
                resolved-at: none,
                rating: none
            })
            (map-set ticket-sla new-ticket-id {
                response-deadline: (+ block-height (get response sla-deadlines)),
                resolution-deadline: (+ block-height (get resolution sla-deadlines)),
                first-response-time: none,
                sla-breached: false
            })
            (add-ticket-to-customer tx-sender new-ticket-id)
            (var-set ticket-counter new-ticket-id)
            (ok new-ticket-id)
        )
    )
)

(define-public (assign-ticket (ticket-id uint) (agent-principal principal))
    (let ((ticket (unwrap! (map-get? tickets ticket-id) ERR-TICKET-NOT-FOUND))
          (agent-data (unwrap! (map-get? agents agent-principal) ERR-AGENT-NOT-FOUND)))
        (asserts! (is-contract-owner tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-none (get agent ticket)) ERR-TICKET-ALREADY-ASSIGNED)
        (asserts! (get active agent-data) ERR-AGENT-NOT-FOUND)
        (map-set tickets ticket-id (merge ticket {
            agent: (some agent-principal),
            status: STATUS-IN-PROGRESS,
            updated-at: block-height
        }))
        (add-ticket-to-agent agent-principal ticket-id)
        (ok true)
    )
)

(define-public (update-ticket-status (ticket-id uint) (new-status uint))
    (let ((ticket (unwrap! (map-get? tickets ticket-id) ERR-TICKET-NOT-FOUND)))
        (asserts! (is-valid-status new-status) ERR-INVALID-STATUS)
        (asserts! (or (is-eq tx-sender (get customer ticket))
                      (is-eq (some tx-sender) (get agent ticket))
                      (is-contract-owner tx-sender)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (is-eq (get status ticket) STATUS-CLOSED)) ERR-TICKET-ALREADY-CLOSED)
        (if (is-eq new-status STATUS-RESOLVED)
            (map-set tickets ticket-id (merge ticket {
                status: new-status,
                updated-at: block-height,
                resolved-at: (some block-height)
            }))
            (map-set tickets ticket-id (merge ticket {
                status: new-status,
                updated-at: block-height
            }))
        )
        (ok true)
    )
)

(define-public (close-ticket (ticket-id uint))
    (let ((ticket (unwrap! (map-get? tickets ticket-id) ERR-TICKET-NOT-FOUND)))
        (asserts! (or (is-eq tx-sender (get customer ticket))
                      (is-contract-owner tx-sender)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get status ticket) STATUS-RESOLVED) ERR-INVALID-STATUS)
        (map-set tickets ticket-id (merge ticket {
            status: STATUS-CLOSED,
            updated-at: block-height
        }))
        (ok true)
    )
)

(define-public (rate-ticket (ticket-id uint) (rating uint))
    (let ((ticket (unwrap! (map-get? tickets ticket-id) ERR-TICKET-NOT-FOUND))
          (agent-principal (unwrap! (get agent ticket) ERR-AGENT-NOT-FOUND))
          (agent-data (unwrap! (map-get? agents agent-principal) ERR-AGENT-NOT-FOUND)))
        (asserts! (is-eq tx-sender (get customer ticket)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get status ticket) STATUS-CLOSED) ERR-TICKET-NOT-CLOSED)
        (asserts! (is-none (get rating ticket)) ERR-ALREADY-RATED)
        (asserts! (and (>= rating u1) (<= rating u5)) ERR-INVALID-RATING)
        (let ((total-ratings (+ (get total-ratings agent-data) u1))
              (new-average (/ (+ (* (get average-rating agent-data) (get total-ratings agent-data)) rating) total-ratings)))
            (map-set tickets ticket-id (merge ticket {
                rating: (some rating),
                updated-at: block-height
            }))
            (map-set agents agent-principal (merge agent-data {
                tickets-handled: (+ (get tickets-handled agent-data) u1),
                average-rating: new-average,
                total-ratings: total-ratings
            }))
            (ok true)
        )
    )
)

(define-public (toggle-agent-status (agent-principal principal))
    (let ((agent-data (unwrap! (map-get? agents agent-principal) ERR-AGENT-NOT-FOUND)))
        (asserts! (is-contract-owner tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-standard agent-principal) ERR-INVALID-INPUT)
        (map-set agents agent-principal (merge agent-data {
            active: (not (get active agent-data))
        }))
        (ok true)
    )
)

(define-public (update-ticket-priority (ticket-id uint) (new-priority uint))
    (let ((ticket (unwrap! (map-get? tickets ticket-id) ERR-TICKET-NOT-FOUND)))
        (asserts! (is-valid-priority new-priority) ERR-INVALID-PRIORITY)
        (asserts! (or (is-contract-owner tx-sender)
                      (is-eq (some tx-sender) (get agent ticket))) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (is-eq (get status ticket) STATUS-CLOSED)) ERR-TICKET-ALREADY-CLOSED)
        (map-set tickets ticket-id (merge ticket {
            priority: new-priority,
            updated-at: block-height
        }))
        (ok true)
    )
)

(define-public (add-ticket-response (ticket-id uint) (message (string-ascii 500)))
    (let ((ticket (unwrap! (map-get? tickets ticket-id) ERR-TICKET-NOT-FOUND))
          (current-responses (get-ticket-responses ticket-id))
          (is-agent-response (is-agent tx-sender))
          (sla-data (unwrap! (map-get? ticket-sla ticket-id) ERR-TICKET-NOT-FOUND)))
        (asserts! (is-valid-message message) ERR-INVALID-INPUT)
        (asserts! (or (is-eq tx-sender (get customer ticket))
                      (is-eq (some tx-sender) (get agent ticket))
                      (is-contract-owner tx-sender)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (is-eq (get status ticket) STATUS-CLOSED)) ERR-TICKET-ALREADY-CLOSED)
        (let ((new-response {
                responder: tx-sender,
                message: message,
                timestamp: block-height,
                is-agent: is-agent-response
              }))
            (map-set ticket-responses ticket-id 
                (unwrap-panic (as-max-len? (append current-responses new-response) u50)))
            (if (and is-agent-response (is-none (get first-response-time sla-data)))
                (map-set ticket-sla ticket-id (merge sla-data {
                    first-response-time: (some block-height),
                    sla-breached: (> block-height (get response-deadline sla-data))
                }))
                true
            )
            (ok true)
        )
    )
)

(define-public (escalate-ticket (ticket-id uint) (reason (string-ascii 300)))
    (let ((ticket (unwrap! (map-get? tickets ticket-id) ERR-TICKET-NOT-FOUND))
          (existing-escalation (map-get? escalations ticket-id)))
        (asserts! (is-valid-reason reason) ERR-INVALID-INPUT)
        (asserts! (is-none existing-escalation) ERR-INVALID-ESCALATION)
        (asserts! (or (is-eq tx-sender (get customer ticket))
                      (is-eq (some tx-sender) (get agent ticket))) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-some (get agent ticket)) ERR-TICKET-NOT-ASSIGNED)
        (asserts! (not (is-eq (get status ticket) STATUS-CLOSED)) ERR-TICKET-ALREADY-CLOSED)
        (map-set escalations ticket-id {
            ticket-id: ticket-id,
            escalated-by: tx-sender,
            reason: reason,
            escalated-at: block-height,
            resolved: false,
            resolved-at: none
        })
        (map-set tickets ticket-id (merge ticket {
            priority: PRIORITY-CRITICAL,
            updated-at: block-height
        }))
        (ok true)
    )
)

(define-public (resolve-escalation (ticket-id uint))
    (let ((escalation (unwrap! (map-get? escalations ticket-id) ERR-TICKET-NOT-FOUND)))
        (asserts! (is-contract-owner tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (get resolved escalation)) ERR-INVALID-ESCALATION)
        (map-set escalations ticket-id (merge escalation {
            resolved: true,
            resolved-at: (some block-height)
        }))
        (ok true)
    )
)

(define-public (create-knowledge-article (title (string-ascii 100)) (content (string-ascii 1000)) (category (string-ascii 50)))
    (begin
        (asserts! (or (is-agent tx-sender) (is-contract-owner tx-sender)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-title title) ERR-INVALID-INPUT)
        (asserts! (is-valid-content content) ERR-INVALID-INPUT)
        (asserts! (is-valid-category category) ERR-INVALID-INPUT)
        (let ((new-article-id (+ (var-get knowledge-base-counter) u1)))
            (map-set knowledge-base new-article-id {
                article-id: new-article-id,
                title: title,
                content: content,
                category: category,
                created-by: tx-sender,
                created-at: block-height,
                views: u0,
                helpful-count: u0
            })
            (var-set knowledge-base-counter new-article-id)
            (ok new-article-id)
        )
    )
)

(define-public (increment-article-views (article-id uint))
    (let ((article (unwrap! (map-get? knowledge-base article-id) ERR-TICKET-NOT-FOUND)))
        (asserts! (> article-id u0) ERR-INVALID-INPUT)
        (asserts! (<= article-id (var-get knowledge-base-counter)) ERR-TICKET-NOT-FOUND)
        (map-set knowledge-base article-id (merge article {
            views: (+ (get views article) u1)
        }))
        (ok true)
    )
)

(define-public (mark-article-helpful (article-id uint))
    (let ((article (unwrap! (map-get? knowledge-base article-id) ERR-TICKET-NOT-FOUND)))
        (asserts! (> article-id u0) ERR-INVALID-INPUT)
        (asserts! (<= article-id (var-get knowledge-base-counter)) ERR-TICKET-NOT-FOUND)
        (map-set knowledge-base article-id (merge article {
            helpful-count: (+ (get helpful-count article) u1)
        }))
        (ok true)
    )
)

(define-public (check-sla-breach (ticket-id uint))
    (let ((ticket (unwrap! (map-get? tickets ticket-id) ERR-TICKET-NOT-FOUND))
          (sla-data (unwrap! (map-get? ticket-sla ticket-id) ERR-TICKET-NOT-FOUND)))
        (if (and (not (is-eq (get status ticket) STATUS-CLOSED))
                 (> block-height (get resolution-deadline sla-data)))
            (begin
                (map-set ticket-sla ticket-id (merge sla-data {
                    sla-breached: true
                }))
                (ok true)
            )
            (ok false)
        )
    )
)