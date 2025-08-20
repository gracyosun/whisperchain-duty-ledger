;; WhisperChain Duty Ledger - Silent task recording mechanism
;; A decentralized protocol for managing user-defined computational tasks
;; Enables secure task lifecycle management with temporal constraints

;; Core data structure mapping user principals to their registered tasks
;; Each principal can maintain one active task with contextual metadata
(define-map registered-tasks
    principal
    {
        task-description: (string-ascii 100),
        execution-status: bool
    }
)

;; Temporal tracking system for task deadline management
;; Maintains block-based scheduling with notification mechanisms
(define-map task-scheduling
    principal
    {
        deadline-block: uint,
        notification-sent: bool
    }
)

;; Task priority classification infrastructure
;; Implements three-tier priority system for resource allocation
(define-map task-priority-levels
    principal
    {
        priority-level: uint
    }
)

;; System response constants for standardized error handling
(define-constant TASK-EXISTS-ERROR (err u409))
(define-constant INVALID-INPUT-ERROR (err u400))
(define-constant TASK-NOT-FOUND-ERROR (err u404))

;; Core function for task registration within the protocol
;; Validates input parameters and establishes new task entries
(define-public (register-new-task 
    (task-description (string-ascii 100)))
    (let
        (
            (caller-principal tx-sender)
            (current-task-entry (map-get? registered-tasks caller-principal))
        )
        (if (is-none current-task-entry)
            (begin
                (if (is-eq task-description "")
                    (err INVALID-INPUT-ERROR)
                    (begin
                        (map-set registered-tasks caller-principal
                            {
                                task-description: task-description,
                                execution-status: false
                            }
                        )
                        (ok "Task registration completed successfully.")
                    )
                )
            )
            (err TASK-EXISTS-ERROR)
        )
    )
)

;; Task modification interface for updating existing entries
;; Allows concurrent updates to description and execution status
(define-public (modify-task-details
    (task-description (string-ascii 100))
    (execution-status bool))
    (let
        (
            (caller-principal tx-sender)
            (current-task-entry (map-get? registered-tasks caller-principal))
        )
        (if (is-some current-task-entry)
            (begin
                (if (is-eq task-description "")
                    (err INVALID-INPUT-ERROR)
                    (begin
                        (if (or (is-eq execution-status true) (is-eq execution-status false))
                            (begin
                                (map-set registered-tasks caller-principal
                                    {
                                        task-description: task-description,
                                        execution-status: execution-status
                                    }
                                )
                                (ok "Task modification completed successfully.")
                            )
                            (err INVALID-INPUT-ERROR)
                        )
                    )
                )
            )
            (err TASK-NOT-FOUND-ERROR)
        )
    )
)

;; Task removal function for protocol cleanup operations
;; Permanently removes task entries from the registry
(define-public (remove-task-entry)
    (let
        (
            (caller-principal tx-sender)
            (current-task-entry (map-get? registered-tasks caller-principal))
        )
        (if (is-some current-task-entry)
            (begin
                (map-delete registered-tasks caller-principal)
                (ok "Task removal completed successfully.")
            )
            (err TASK-NOT-FOUND-ERROR)
        )
    )
)

;; Temporal constraint configuration for task scheduling
;; Establishes future block-based deadlines with notification tracking
(define-public (configure-task-deadline (block-offset uint))
    (let
        (
            (caller-principal tx-sender)
            (current-task-entry (map-get? registered-tasks caller-principal))
            (target-deadline (+ block-height block-offset))
        )
        (if (is-some current-task-entry)
            (if (> block-offset u0)
                (begin
                    (map-set task-scheduling caller-principal
                        {
                            deadline-block: target-deadline,
                            notification-sent: false
                        }
                    )
                    (ok "Task deadline configuration completed successfully.")
                )
                (err INVALID-INPUT-ERROR)
            )
            (err TASK-NOT-FOUND-ERROR)
        )
    )
)

;; Priority level assignment for task resource allocation
;; Implements bounded priority values within acceptable ranges
(define-public (set-task-priority (priority-level uint))
    (let
        (
            (caller-principal tx-sender)
            (current-task-entry (map-get? registered-tasks caller-principal))
        )
        (if (is-some current-task-entry)
            (if (and (>= priority-level u1) (<= priority-level u3))
                (begin
                    (map-set task-priority-levels caller-principal
                        {
                            priority-level: priority-level
                        }
                    )
                    (ok "Task priority assignment completed successfully.")
                )
                (err INVALID-INPUT-ERROR)
            )
            (err TASK-NOT-FOUND-ERROR)
        )
    )
)

;; Task validation and metadata retrieval interface
;; Provides comprehensive task status information to callers
(define-public (validate-task-status)
    (let
        (
            (caller-principal tx-sender)
            (current-task-entry (map-get? registered-tasks caller-principal))
        )
        (if (is-some current-task-entry)
            (let
                (
                    (task-data (unwrap! current-task-entry TASK-NOT-FOUND-ERROR))
                    (task-context (get task-description task-data))
                    (task-completion (get execution-status task-data))
                )
                (ok {
                    exists: true,
                    context-size: (len task-context),
                    is-fulfilled: task-completion
                })
            )
            (ok {
                exists: false,
                context-size: u0,
                is-fulfilled: false
            })
        )
    )
)

;; Task delegation mechanism for multi-principal operations
;; Enables task assignment to specified target principals
(define-public (delegate-task-to-principal
    (target-principal principal)
    (task-description (string-ascii 100)))
    (let
        (
            (target-task-entry (map-get? registered-tasks target-principal))
        )
        (if (is-none target-task-entry)
            (begin
                (if (is-eq task-description "")
                    (err INVALID-INPUT-ERROR)
                    (begin
                        (map-set registered-tasks target-principal
                            {
                                task-description: task-description,
                                execution-status: false
                            }
                        )
                        (ok "Task delegation completed successfully.")
                    )
                )
            )
            (err TASK-EXISTS-ERROR)
        )
    )
)

