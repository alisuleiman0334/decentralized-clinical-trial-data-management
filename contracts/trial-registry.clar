;; Trial Registry Contract
;; Manages clinical trial registration, participant enrollment, and regulatory compliance

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-ALREADY-EXISTS (err u201))
(define-constant ERR-NOT-FOUND (err u202))
(define-constant ERR-INVALID-DATA (err u203))
(define-constant ERR-TRIAL-CLOSED (err u204))
(define-constant ERR-ENROLLMENT-FULL (err u205))
(define-constant ERR-INSUFFICIENT-PERMISSIONS (err u206))
(define-constant ERR-INVALID-TIMESTAMP (err u207))
(define-constant ERR-PROTOCOL-LOCKED (err u208))
(define-constant ERR-CONSENT-EXPIRED (err u209))
(define-constant ERR-REGULATORY-VIOLATION (err u210))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MAX-TRIAL-DURATION u1460) ;; 4 years in days
(define-constant CONSENT-VALIDITY-PERIOD u31536000) ;; 1 year in seconds
(define-constant AMENDMENT-REVIEW-PERIOD u172800) ;; 48 hours for protocol amendments
(define-constant RESULT-PUBLICATION-DEADLINE u31536000) ;; 12 months for result publication

;; Data structures
(define-map clinical-trials
  { trial-id: uint }
  {
    title: (string-ascii 500),
    protocol-type: (string-ascii 100), ;; "randomized-controlled-trial", "observational", "case-control"
    principal-investigator: principal,
    sponsor-organization: (string-ascii 300),
    target-enrollment: uint,
    current-enrollment: uint,
    estimated-duration: uint, ;; in days
    start-date: uint,
    completion-date: (optional uint),
    trial-phase: (string-ascii 50), ;; "phase-i", "phase-ii", "phase-iii", "phase-iv", "pilot"
    intervention-type: (string-ascii 100),
    primary-endpoint: (string-ascii 500),
    inclusion-criteria: (string-ascii 1000),
    exclusion-criteria: (string-ascii 1000),
    status: (string-ascii 50), ;; "recruiting", "active", "completed", "terminated", "suspended"
    regulatory-approvals: (list 10 (string-ascii 100)),
    public-results: bool,
    results-published: bool,
    protocol-version: uint,
    registration-time: uint,
    last-updated: uint
  })

(define-map trial-participants
  { trial-id: uint, participant-hash: (string-ascii 128) }
  {
    enrollment-date: uint,
    consent-signature-hash: (string-ascii 128),
    consent-version: (string-ascii 50),
    consent-expiry: uint,
    randomization-group: (optional (string-ascii 50)),
    enrollment-site: principal,
    study-completion-status: (string-ascii 50), ;; "active", "completed", "withdrawn", "lost-to-followup"
    withdrawal-date: (optional uint),
    withdrawal-reason: (optional (string-ascii 300)),
    adverse-events-count: uint,
    visit-compliance-rate: uint, ;; percentage
    data-quality_score: uint,
    last-visit-date: (optional uint)
  })

(define-map principal-investigators
  { investigator: principal }
  {
    name: (string-ascii 200),
    institution: (string-ascii 300),
    credentials: (list 10 (string-ascii 100)), ;; "md", "phd", "board-certified"
    specialization: (string-ascii 200),
    verification-status: (string-ascii 50), ;; "verified", "pending", "suspended"
    active-trials: uint,
    completed-trials: uint,
    gcp-certification: (string-ascii 128), ;; Good Clinical Practice certification hash
    gcp-expiry: uint,
    regulatory-violations: uint,
    verification-time: uint,
    last-activity: uint
  })

(define-map trial-results
  { trial-id: uint }
  {
    primary-outcome-met: bool,
    primary-outcome-description: (string-ascii 500),
    statistical-significance: (string-ascii 100),
    confidence-interval: (string-ascii 100),
    secondary-outcomes: (list 10 (string-ascii 300)),
    adverse-event-summary: (string-ascii 1000),
    publication-references: (list 5 (string-ascii 200)),
    raw-data-availability: bool,
    results-hash: (string-ascii 128),
    publication-date: uint,
    published-by: principal,
    peer-reviewed: bool,
    regulatory-submission: (list 5 (string-ascii 100))
  })

(define-map protocol-amendments
  { trial-id: uint, amendment-id: uint }
  {
    amendment-type: (string-ascii 100), ;; "inclusion-criteria", "endpoint-modification", "safety-update"
    description: (string-ascii 1000),
    justification: (string-ascii 500),
    submitted-by: principal,
    submission-time: uint,
    review-deadline: uint,
    approval-status: (string-ascii 50), ;; "pending", "approved", "rejected", "requires-revision"
    approved-by: (optional principal),
    approval-time: (optional uint),
    regulatory-notification: bool,
    implementation-date: (optional uint),
    affected-participants: uint
  })

(define-map regulatory-filings
  { filing-id: uint }
  {
    trial-id: uint,
    regulatory-body: (string-ascii 100), ;; "FDA", "EMA", "PMDA", "Health-Canada"
    filing-type: (string-ascii 100), ;; "IND", "IDE", "CTA", "IMP", "protocol-deviation"
    submission-date: uint,
    reference-number: (string-ascii 200),
    status: (string-ascii 50), ;; "submitted", "under-review", "approved", "rejected", "clarification-requested"
    response-deadline: (optional uint),
    approval-date: (optional uint),
    conditions: (optional (string-ascii 1000)),
    filing-hash: (string-ascii 128),
    submitted-by: principal
  })

(define-map safety-monitoring
  { monitoring-id: uint }
  {
    trial-id: uint,
    safety-event-type: (string-ascii 100), ;; "adverse-event", "serious-adverse-event", "uade", "susar"
    event-description: (string-ascii 1000),
    participant-hash: (string-ascii 128),
    severity: (string-ascii 50), ;; "mild", "moderate", "severe", "life-threatening", "fatal"
    causality-assessment: (string-ascii 100), ;; "unrelated", "unlikely", "possible", "probable", "definite"
    reported-by: principal,
    report-date: uint,
    regulatory-reporting-required: bool,
    regulatory_report_date: (optional uint),
    follow-up-required: bool,
    resolution-status: (string-ascii 50), ;; "ongoing", "resolved", "resolved-with-sequelae", "fatal"
    resolution-date: (optional uint)
  })

(define-map institutional-review-boards
  { irb-id: (string-ascii 100) }
  {
    institution-name: (string-ascii 300),
    irb-registration: (string-ascii 200),
    chairperson: (string-ascii 200),
    accreditation: (list 5 (string-ascii 100)),
    review-capacity: uint,
    active-protocols: uint,
    approval-authority: (list 10 (string-ascii 100)),
    contact-information: (string-ascii 300),
    last_inspection: (optional uint),
    inspection-status: (string-ascii 50),
    certification-expiry: uint
  })

;; Counters and tracking
(define-data-var trial-counter uint u0)
(define-data-var amendment-counter uint u0)
(define-data-var filing-counter uint u0)
(define-data-var safety-counter uint u0)
(define-data-var registry-enabled bool true)

;; Access control for regulatory oversight
(define-map regulatory-authorities
  { authority: principal }
  {
    jurisdiction: (string-ascii 100), ;; "US", "EU", "Japan", "Canada", "Global"
    authority-type: (string-ascii 100), ;; "FDA", "EMA", "PMDA", "Health-Canada", "IRB"
    oversight-scope: (list 20 (string-ascii 100)),
    authorized-by: principal,
    authorization-time: uint,
    active: bool
  })

(define-map trial-oversight
  { trial-id: uint, oversight-body: principal }
  {
    oversight-type: (string-ascii 100), ;; "regulatory", "ethical", "safety", "data-monitoring"
    granted-permissions: (list 15 (string-ascii 100)),
    assigned-date: uint,
    last-review-date: (optional uint),
    next-review_due: (optional uint),
    compliance-status: (string-ascii 50),
    findings: uint,
    active: bool
  })

;; Public functions

;; Register a new clinical trial protocol
(define-public (register-clinical-trial 
  (title (string-ascii 500)) 
  (protocol-type (string-ascii 100)) 
  (target-enrollment uint) 
  (estimated-duration uint) 
  (principal-investigator principal))
  (let ((current-time (unwrap-panic (get-block-info? time (- block-height u1))))
        (trial-id (+ (var-get trial-counter) u1)))
    
    (asserts! (is-verified-investigator principal-investigator) ERR-NOT-AUTHORIZED)
    (asserts! (> (len title) u20) ERR-INVALID-DATA)
    (asserts! (and (> target-enrollment u0) (<= target-enrollment u10000)) ERR-INVALID-DATA)
    (asserts! (and (> estimated-duration u30) (<= estimated-duration MAX-TRIAL-DURATION)) ERR-INVALID-DATA)
    
    (map-set clinical-trials
      { trial-id: trial-id }
      {
        title: title,
        protocol-type: protocol-type,
        principal-investigator: principal-investigator,
        sponsor-organization: "",
        target-enrollment: target-enrollment,
        current-enrollment: u0,
        estimated-duration: estimated-duration,
        start-date: current-time,
        completion-date: none,
        trial-phase: "phase-ii",
        intervention-type: "",
        primary-endpoint: "",
        inclusion-criteria: "",
        exclusion-criteria: "",
        status: "recruiting",
        regulatory-approvals: (list),
        public-results: false,
        results-published: false,
        protocol-version: u1,
        registration-time: current-time,
        last-updated: current-time
      })
    
    (var-set trial-counter trial-id)
    (ok trial-id)))

;; Enroll participant with verified consent
(define-public (enroll-participant 
  (trial-id uint) 
  (participant-hash (string-ascii 128)) 
  (consent-signature-hash (string-ascii 128)) 
  (consent-version (string-ascii 50)))
  (let ((trial-info (unwrap! (map-get? clinical-trials { trial-id: trial-id }) ERR-NOT-FOUND))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1)))))
    
    (asserts! (is-eq (get status trial-info) "recruiting") ERR-TRIAL-CLOSED)
    (asserts! (< (get current-enrollment trial-info) (get target-enrollment trial-info)) ERR-ENROLLMENT-FULL)
    (asserts! (is-none (map-get? trial-participants { trial-id: trial-id, participant-hash: participant-hash })) ERR-ALREADY-EXISTS)
    (asserts! (> (len consent-signature-hash) u20) ERR-INVALID-DATA)
    (asserts! (has-enrollment-permission tx-sender trial-id) ERR-INSUFFICIENT-PERMISSIONS)
    
    (map-set trial-participants
      { trial-id: trial-id, participant-hash: participant-hash }
      {
        enrollment-date: current-time,
        consent-signature-hash: consent-signature-hash,
        consent-version: consent-version,
        consent-expiry: (+ current-time CONSENT-VALIDITY-PERIOD),
        randomization-group: none,
        enrollment-site: tx-sender,
        study-completion-status: "active",
        withdrawal-date: none,
        withdrawal-reason: none,
        adverse-events-count: u0,
        visit-compliance-rate: u100,
        data-quality_score: u100,
        last-visit-date: none
      })
    
    ;; Update trial enrollment count
    (map-set clinical-trials
      { trial-id: trial-id }
      (merge trial-info { 
        current-enrollment: (+ (get current-enrollment trial-info) u1),
        last-updated: current-time
      }))
    
    (ok true)))

;; Update trial status and phase progression
(define-public (update-trial-status 
  (trial-id uint) 
  (new-status (string-ascii 50)) 
  (completion-reason (optional (string-ascii 300))))
  (let ((trial-info (unwrap! (map-get? clinical-trials { trial-id: trial-id }) ERR-NOT-FOUND))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1)))))
    
    (asserts! (is-eq tx-sender (get principal-investigator trial-info)) ERR-NOT-AUTHORIZED)
    (asserts! (> (len new-status) u3) ERR-INVALID-DATA)
    
    (let ((updated-trial (merge trial-info {
            status: new-status,
            last-updated: current-time,
            completion-date: (if (or (is-eq new-status "completed") (is-eq new-status "terminated"))
                               (some current-time)
                               (get completion-date trial-info))
          })))
      
      (map-set clinical-trials { trial-id: trial-id } updated-trial)
      (ok true))))

;; Submit and publish trial results for transparency
(define-public (submit-trial-results 
  (trial-id uint) 
  (primary-outcome-met bool) 
  (primary-outcome-description (string-ascii 500)) 
  (results-hash (string-ascii 128)))
  (let ((trial-info (unwrap! (map-get? clinical-trials { trial-id: trial-id }) ERR-NOT-FOUND))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1)))))
    
    (asserts! (is-eq tx-sender (get principal-investigator trial-info)) ERR-NOT-AUTHORIZED)
    (asserts! (or (is-eq (get status trial-info) "completed") (is-eq (get status trial-info) "terminated")) ERR-INVALID-DATA)
    (asserts! (> (len primary-outcome-description) u50) ERR-INVALID-DATA)
    (asserts! (> (len results-hash) u20) ERR-INVALID-DATA)
    
    (map-set trial-results
      { trial-id: trial-id }
      {
        primary-outcome-met: primary-outcome-met,
        primary-outcome-description: primary-outcome-description,
        statistical-significance: "p<0.05",
        confidence-interval: "95%",
        secondary-outcomes: (list),
        adverse-event-summary: "",
        publication-references: (list),
        raw-data-availability: false,
        results-hash: results-hash,
        publication-date: current-time,
        published-by: tx-sender,
        peer-reviewed: false,
        regulatory-submission: (list)
      })
    
    ;; Mark trial as having published results
    (map-set clinical-trials
      { trial-id: trial-id }
      (merge trial-info { 
        results-published: true,
        public-results: true,
        last-updated: current-time
      }))
    
    (ok true)))

;; Verify and register principal investigators
(define-public (verify-investigator 
  (investigator principal) 
  (name (string-ascii 200)) 
  (institution (string-ascii 300)) 
  (gcp-certification (string-ascii 128)))
  (let ((current-time (unwrap-panic (get-block-info? time (- block-height u1)))))
    
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> (len name) u5) ERR-INVALID-DATA)
    (asserts! (> (len institution) u10) ERR-INVALID-DATA)
    (asserts! (> (len gcp-certification) u20) ERR-INVALID-DATA)
    
    (map-set principal-investigators
      { investigator: investigator }
      {
        name: name,
        institution: institution,
        credentials: (list "md" "gcp-certified"),
        specialization: "clinical-research",
        verification-status: "verified",
        active-trials: u0,
        completed-trials: u0,
        gcp-certification: gcp-certification,
        gcp-expiry: (+ current-time u94608000), ;; 3 years
        regulatory-violations: u0,
        verification-time: current-time,
        last-activity: current-time
      })
    
    (ok true)))

;; Submit protocol amendments for review
(define-public (approve-protocol-amendment 
  (trial-id uint) 
  (amendment-type (string-ascii 100)) 
  (description (string-ascii 1000)) 
  (justification (string-ascii 500)))
  (let ((trial-info (unwrap! (map-get? clinical-trials { trial-id: trial-id }) ERR-NOT-FOUND))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
        (amendment-id (+ (var-get amendment-counter) u1)))
    
    (asserts! (is-eq tx-sender (get principal-investigator trial-info)) ERR-NOT-AUTHORIZED)
    (asserts! (> (len description) u50) ERR-INVALID-DATA)
    (asserts! (> (len justification) u30) ERR-INVALID-DATA)
    (asserts! (not (is-eq (get status trial-info) "completed")) ERR-PROTOCOL-LOCKED)
    
    (map-set protocol-amendments
      { trial-id: trial-id, amendment-id: amendment-id }
      {
        amendment-type: amendment-type,
        description: description,
        justification: justification,
        submitted-by: tx-sender,
        submission-time: current-time,
        review-deadline: (+ current-time AMENDMENT-REVIEW-PERIOD),
        approval-status: "pending",
        approved-by: none,
        approval-time: none,
        regulatory-notification: false,
        implementation-date: none,
        affected-participants: (get current-enrollment trial-info)
      })
    
    (var-set amendment-counter amendment-id)
    (ok amendment-id)))

;; Submit regulatory filings for compliance
(define-public (submit-regulatory-filing 
  (trial-id uint) 
  (regulatory-body (string-ascii 100)) 
  (filing-type (string-ascii 100)) 
  (filing-hash (string-ascii 128)))
  (let ((trial-info (unwrap! (map-get? clinical-trials { trial-id: trial-id }) ERR-NOT-FOUND))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
        (filing-id (+ (var-get filing-counter) u1)))
    
    (asserts! (is-eq tx-sender (get principal-investigator trial-info)) ERR-NOT-AUTHORIZED)
    (asserts! (> (len regulatory-body) u2) ERR-INVALID-DATA)
    (asserts! (> (len filing-type) u3) ERR-INVALID-DATA)
    (asserts! (> (len filing-hash) u20) ERR-INVALID-DATA)
    
    (map-set regulatory-filings
      { filing-id: filing-id }
      {
        trial-id: trial-id,
        regulatory-body: regulatory-body,
        filing-type: filing-type,
        submission-date: current-time,
        reference-number: "",
        status: "submitted",
        response-deadline: (some (+ current-time u2592000)), ;; 30 days
        approval-date: none,
        conditions: none,
        filing-hash: filing-hash,
        submitted-by: tx-sender
      })
    
    (var-set filing-counter filing-id)
    (ok filing-id)))

;; Monitor and report safety signals and adverse events
(define-public (monitor-safety-signals 
  (trial-id uint) 
  (participant-hash (string-ascii 128)) 
  (event-description (string-ascii 1000)) 
  (severity (string-ascii 50)))
  (let ((trial-info (unwrap! (map-get? clinical-trials { trial-id: trial-id }) ERR-NOT-FOUND))
        (participant-info (unwrap! (map-get? trial-participants { trial-id: trial-id, participant-hash: participant-hash }) ERR-NOT-FOUND))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
        (monitoring-id (+ (var-get safety-counter) u1)))
    
    (asserts! (has-safety-reporting-permission tx-sender trial-id) ERR-INSUFFICIENT-PERMISSIONS)
    (asserts! (> (len event-description) u20) ERR-INVALID-DATA)
    (asserts! (or (is-eq severity "mild") (is-eq severity "moderate") (is-eq severity "severe")) ERR-INVALID-DATA)
    
    (map-set safety-monitoring
      { monitoring-id: monitoring-id }
      {
        trial-id: trial-id,
        safety-event-type: "adverse-event",
        event-description: event-description,
        participant-hash: participant-hash,
        severity: severity,
        causality-assessment: "possible",
        reported-by: tx-sender,
        report-date: current-time,
        regulatory-reporting-required: (or (is-eq severity "severe") (is-eq severity "life-threatening")),
        regulatory_report_date: none,
        follow-up-required: true,
        resolution-status: "ongoing",
        resolution-date: none
      })
    
    ;; Update participant adverse event count
    (map-set trial-participants
      { trial-id: trial-id, participant-hash: participant-hash }
      (merge participant-info {
        adverse-events-count: (+ (get adverse-events-count participant-info) u1)
      }))
    
    (var-set safety-counter monitoring-id)
    (ok monitoring-id)))

;; Generate regulatory compliance reports
(define-public (generate-compliance-report 
  (trial-id uint) 
  (report-type (string-ascii 50)) 
  (regulatory-body (string-ascii 100)))
  (let ((trial-info (unwrap! (map-get? clinical-trials { trial-id: trial-id }) ERR-NOT-FOUND))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1)))))
    
    (asserts! (has-regulatory-oversight tx-sender trial-id) ERR-INSUFFICIENT-PERMISSIONS)
    (asserts! (> (len report-type) u5) ERR-INVALID-DATA)
    
    ;; Simulate compliance report generation
    (let ((compliance-status (assess-trial-compliance trial-id)))
      (ok compliance-status))))

;; Conduct GCP audits of trial conduct
(define-public (audit-trial-conduct 
  (trial-id uint) 
  (audit-scope (list 10 (string-ascii 100))))
  (let ((trial-info (unwrap! (map-get? clinical-trials { trial-id: trial-id }) ERR-NOT-FOUND))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1)))))
    
    (asserts! (has-audit-permission tx-sender) ERR-INSUFFICIENT-PERMISSIONS)
    (asserts! (> (len audit-scope) u0) ERR-INVALID-DATA)
    
    ;; Simulate comprehensive GCP audit
    (let ((audit-findings (conduct-gcp-audit trial-id audit-scope)))
      (ok audit-findings))))

;; Read-only functions

;; Get clinical trial information
(define-read-only (get-clinical-trial (trial-id uint))
  (map-get? clinical-trials { trial-id: trial-id }))

;; Get participant information (privacy-preserving)
(define-read-only (get-participant-info (trial-id uint) (participant-hash (string-ascii 128)))
  (map-get? trial-participants { trial-id: trial-id, participant-hash: participant-hash }))

;; Get principal investigator information
(define-read-only (get-investigator-info (investigator principal))
  (map-get? principal-investigators { investigator: investigator }))

;; Get trial results
(define-read-only (get-trial-results (trial-id uint))
  (map-get? trial-results { trial-id: trial-id }))

;; Get protocol amendment details
(define-read-only (get-protocol-amendment (trial-id uint) (amendment-id uint))
  (map-get? protocol-amendments { trial-id: trial-id, amendment-id: amendment-id }))

;; Get regulatory filing information
(define-read-only (get-regulatory-filing (filing-id uint))
  (map-get? regulatory-filings { filing-id: filing-id }))

;; Get safety monitoring data
(define-read-only (get-safety-monitoring (monitoring-id uint))
  (map-get? safety-monitoring { monitoring-id: monitoring-id }))

;; Check if investigator is verified
(define-read-only (is-verified-investigator (investigator principal))
  (match (map-get? principal-investigators { investigator: investigator })
    investigator-info (is-eq (get verification-status investigator-info) "verified")
    false))

;; Check enrollment permission for specific trial
(define-read-only (has-enrollment-permission (enrolling-site principal) (trial-id uint))
  (match (map-get? trial-oversight { trial-id: trial-id, oversight-body: enrolling-site })
    oversight-info (get active oversight-info)
    false))

;; Check safety reporting permissions
(define-read-only (has-safety-reporting-permission (reporter principal) (trial-id uint))
  (match (map-get? trial-oversight { trial-id: trial-id, oversight-body: reporter })
    oversight-info (get active oversight-info)
    false))

;; Check regulatory oversight permissions
(define-read-only (has-regulatory-oversight (authority principal) (trial-id uint))
  (match (map-get? regulatory-authorities { authority: authority })
    authority-info (get active authority-info)
    false))

;; Check audit permissions
(define-read-only (has-audit-permission (auditor principal))
  (match (map-get? regulatory-authorities { authority: auditor })
    authority-info (get active authority-info)
    false))

;; Get current trial counter
(define-read-only (get-trial-counter)
  (var-get trial-counter))

;; Get current amendment counter
(define-read-only (get-amendment-counter)
  (var-get amendment-counter))

;; Get current filing counter
(define-read-only (get-filing-counter)
  (var-get filing-counter))

;; Private helper functions

;; Assess overall trial compliance status
(define-private (assess-trial-compliance (trial-id uint))
  ;; Simplified compliance assessment
  "compliant")

;; Conduct comprehensive GCP audit
(define-private (conduct-gcp-audit (trial-id uint) (audit-scope (list 10 (string-ascii 100))))
  ;; Simplified audit result
  u0) ;; 0 findings indicates compliant

;; Validate regulatory filing requirements
(define-private (validate-regulatory-requirements (trial-id uint) (filing-type (string-ascii 100)))
  ;; Simplified validation
  true)

;; Contract initialization
(begin
  (var-set registry-enabled true)
  (print "Trial Registry contract initialized for clinical trial management"))
