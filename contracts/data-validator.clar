;; Data Validator Contract
;; Validates clinical trial data integrity and authenticity for regulatory compliance

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-EXISTS (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-INVALID-DATA (err u103))
(define-constant ERR-EXPIRED-SOURCE (err u104))
(define-constant ERR-VALIDATION-FAILED (err u105))
(define-constant ERR-INSUFFICIENT-PERMISSIONS (err u106))
(define-constant ERR-INVALID-TIMESTAMP (err u107))
(define-constant ERR-DATA-LOCKED (err u108))
(define-constant ERR-INVALID-SIGNATURE (err u109))
(define-constant ERR-AUDIT-PERIOD-ACTIVE (err u110))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-VALIDATION-WINDOW u86400) ;; 24 hours in seconds
(define-constant MAX-DATA-RETENTION u788400000) ;; ~25 years in seconds
(define-constant VALIDATION-EXPIRY u2592000) ;; 30 days for validation proof expiry

;; Data structures
(define-map data-sources
  { source-id: principal }
  {
    name: (string-ascii 200),
    certification-hash: (string-ascii 128),
    authorized-by: principal,
    registration-time: uint,
    expiry-time: uint,
    status: (string-ascii 20), ;; "active", "suspended", "expired"
    data-submissions: uint,
    last-activity: uint
  })

(define-map trial-data-entries
  { trial-id: uint, entry-id: uint }
  {
    source-id: principal,
    data-hash: (string-ascii 128),
    validation-proof: (string-ascii 256),
    submission-time: uint,
    validator: principal,
    visit-number: uint,
    participant-hash: (string-ascii 128),
    data-type: (string-ascii 50), ;; "baseline", "followup", "adverse-event", "lab-result"
    verification-status: (string-ascii 20), ;; "pending", "validated", "flagged", "corrected"
    correction-count: uint,
    locked: bool
  })

(define-map validation-rules
  { trial-id: uint, rule-type: (string-ascii 50) }
  {
    rule-definition: (string-ascii 500),
    created-by: principal,
    creation-time: uint,
    active: bool,
    violation-count: uint,
    last-updated: uint
  })

(define-map data-anomalies
  { anomaly-id: uint }
  {
    trial-id: uint,
    entry-id: uint,
    source-id: principal,
    anomaly-type: (string-ascii 100), ;; "outlier", "missing-data", "protocol-deviation", "integrity-check-fail"
    description: (string-ascii 500),
    flagged-by: principal,
    flag-time: uint,
    resolution-status: (string-ascii 20), ;; "open", "investigating", "resolved", "false-positive"
    resolver: (optional principal),
    resolution-time: (optional uint)
  })

(define-map audit-reports
  { report-id: uint }
  {
    trial-id: uint,
    report-type: (string-ascii 50), ;; "compliance", "data-quality", "deviation", "regulatory"
    start-timestamp: uint,
    end-timestamp: uint,
    generated-by: principal,
    generation-time: uint,
    report-hash: (string-ascii 128),
    regulatory-body: (string-ascii 100), ;; "FDA", "EMA", "ICH", "local-irb"
    finding-count: uint,
    status: (string-ascii 20) ;; "draft", "final", "submitted"
  })

(define-map source-system-validations
  { system-id: (string-ascii 100) }
  {
    system-name: (string-ascii 200),
    validation-criteria: (string-ascii 500),
    certified-by: principal,
    certification-time: uint,
    expiry-time: uint,
    integration-hash: (string-ascii 128),
    compliance-standards: (list 10 (string-ascii 50)), ;; ["21CFR11", "ICH-GCP", "GDPR", etc.]
    validation-status: (string-ascii 20)
  })

;; Counters and tracking
(define-data-var entry-counter uint u0)
(define-data-var anomaly-counter uint u0)
(define-data-var report-counter uint u0)
(define-data-var validation-enabled bool true)

;; Access control lists
(define-map authorized-validators
  { validator: principal }
  {
    permissions: (list 20 (string-ascii 50)),
    authorized-by: principal,
    authorization-time: uint,
    active: bool
  })

(define-map trial-data-controllers
  { trial-id: uint, controller: principal }
  {
    role: (string-ascii 50), ;; "principal-investigator", "data-manager", "monitor", "auditor"
    granted-by: principal,
    granted-time: uint,
    permissions: (list 15 (string-ascii 50)),
    active: bool
  })

;; Public functions

;; Register a clinical site or data collection system as authorized data source
(define-public (register-data-source 
  (source-id principal) 
  (name (string-ascii 200)) 
  (certification-hash (string-ascii 128)) 
  (expiry-year uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? data-sources { source-id: source-id })) ERR-ALREADY-EXISTS)
    (asserts! (> expiry-year u2024) ERR-INVALID-TIMESTAMP)
    
    (let ((current-time (unwrap-panic (get-block-info? time (- block-height u1))))
          (expiry-time (+ current-time (* (- expiry-year u2024) u31536000))))
      
      (map-set data-sources
        { source-id: source-id }
        {
          name: name,
          certification-hash: certification-hash,
          authorized-by: tx-sender,
          registration-time: current-time,
          expiry-time: expiry-time,
          status: "active",
          data-submissions: u0,
          last-activity: current-time
        })
      
      (ok true))))

;; Submit validated clinical trial data
(define-public (submit-trial-data 
  (trial-id uint) 
  (data-hash (string-ascii 128)) 
  (validation-proof (string-ascii 256)) 
  (visit-number uint))
  (let ((source-info (unwrap! (map-get? data-sources { source-id: tx-sender }) ERR-NOT-FOUND))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
        (entry-id (+ (var-get entry-counter) u1)))
    
    (asserts! (is-eq (get status source-info) "active") ERR-NOT-AUTHORIZED)
    (asserts! (> (get expiry-time source-info) current-time) ERR-EXPIRED-SOURCE)
    (asserts! (> (len data-hash) u0) ERR-INVALID-DATA)
    (asserts! (> (len validation-proof) u0) ERR-INVALID-DATA)
    
    ;; Store data entry
    (map-set trial-data-entries
      { trial-id: trial-id, entry-id: entry-id }
      {
        source-id: tx-sender,
        data-hash: data-hash,
        validation-proof: validation-proof,
        submission-time: current-time,
        validator: tx-sender,
        visit-number: visit-number,
        participant-hash: "", ;; To be filled by separate privacy-preserving function
        data-type: "followup",
        verification-status: "pending",
        correction-count: u0,
        locked: false
      })
    
    ;; Update source activity
    (map-set data-sources
      { source-id: tx-sender }
      (merge source-info { 
        data-submissions: (+ (get data-submissions source-info) u1),
        last-activity: current-time 
      }))
    
    (var-set entry-counter entry-id)
    (ok entry-id)))

;; Verify data integrity using cryptographic proofs
(define-public (verify-data-integrity 
  (trial-id uint) 
  (entry-id uint) 
  (integrity-proof (string-ascii 256)))
  (let ((data-entry (unwrap! (map-get? trial-data-entries { trial-id: trial-id, entry-id: entry-id }) ERR-NOT-FOUND))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1)))))
    
    (asserts! (has-validation-permission tx-sender) ERR-INSUFFICIENT-PERMISSIONS)
    (asserts! (not (get locked data-entry)) ERR-DATA-LOCKED)
    
    ;; Simulate integrity verification (in real implementation, would use cryptographic verification)
    (let ((verification-result (and 
                                (> (len integrity-proof) u50)
                                (is-eq (get verification-status data-entry) "pending"))))
      
      (if verification-result
        (begin
          (map-set trial-data-entries
            { trial-id: trial-id, entry-id: entry-id }
            (merge data-entry { 
              verification-status: "validated",
              validator: tx-sender
            }))
          (ok "validated"))
        (begin
          (map-set trial-data-entries
            { trial-id: trial-id, entry-id: entry-id }
            (merge data-entry { verification-status: "flagged" }))
          (ok "flagged"))))))

;; Flag potential data anomalies or protocol deviations
(define-public (flag-data-anomaly 
  (trial-id uint) 
  (entry-id uint) 
  (anomaly-type (string-ascii 100)) 
  (description (string-ascii 500)))
  (let ((data-entry (unwrap! (map-get? trial-data-entries { trial-id: trial-id, entry-id: entry-id }) ERR-NOT-FOUND))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
        (anomaly-id (+ (var-get anomaly-counter) u1)))
    
    (asserts! (has-validation-permission tx-sender) ERR-INSUFFICIENT-PERMISSIONS)
    (asserts! (> (len description) u10) ERR-INVALID-DATA)
    
    (map-set data-anomalies
      { anomaly-id: anomaly-id }
      {
        trial-id: trial-id,
        entry-id: entry-id,
        source-id: (get source-id data-entry),
        anomaly-type: anomaly-type,
        description: description,
        flagged-by: tx-sender,
        flag-time: current-time,
        resolution-status: "open",
        resolver: none,
        resolution-time: none
      })
    
    (var-set anomaly-counter anomaly-id)
    (ok anomaly-id)))

;; Approve data corrections and amendments
(define-public (approve-data-correction 
  (trial-id uint) 
  (entry-id uint) 
  (new-data-hash (string-ascii 128)) 
  (correction-reason (string-ascii 300)))
  (let ((data-entry (unwrap! (map-get? trial-data-entries { trial-id: trial-id, entry-id: entry-id }) ERR-NOT-FOUND))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1)))))
    
    (asserts! (has-data-controller-permission tx-sender trial-id) ERR-INSUFFICIENT-PERMISSIONS)
    (asserts! (not (get locked data-entry)) ERR-DATA-LOCKED)
    (asserts! (< (get correction-count data-entry) u5) ERR-VALIDATION-FAILED) ;; Max 5 corrections
    (asserts! (> (len correction-reason) u20) ERR-INVALID-DATA)
    
    (map-set trial-data-entries
      { trial-id: trial-id, entry-id: entry-id }
      (merge data-entry {
        data-hash: new-data-hash,
        verification-status: "corrected",
        correction-count: (+ (get correction-count data-entry) u1),
        validator: tx-sender
      }))
    
    (ok true)))

;; Set validation rules for specific trials
(define-public (set-validation-rules 
  (trial-id uint) 
  (rule-type (string-ascii 50)) 
  (rule-definition (string-ascii 500)))
  (let ((current-time (unwrap-panic (get-block-info? time (- block-height u1)))))
    
    (asserts! (has-data-controller-permission tx-sender trial-id) ERR-INSUFFICIENT-PERMISSIONS)
    (asserts! (> (len rule-definition) u10) ERR-INVALID-DATA)
    
    (map-set validation-rules
      { trial-id: trial-id, rule-type: rule-type }
      {
        rule-definition: rule-definition,
        created-by: tx-sender,
        creation-time: current-time,
        active: true,
        violation-count: u0,
        last-updated: current-time
      })
    
    (ok true)))

;; Monitor data quality in real-time
(define-public (monitor-data-quality 
  (trial-id uint) 
  (quality-threshold uint))
  (let ((current-time (unwrap-panic (get-block-info? time (- block-height u1)))))
    
    (asserts! (has-validation-permission tx-sender) ERR-INSUFFICIENT-PERMISSIONS)
    (asserts! (and (>= quality-threshold u1) (<= quality-threshold u100)) ERR-INVALID-DATA)
    
    ;; Simulate quality monitoring (in real implementation, would analyze data patterns)
    (let ((quality-score (calculate-quality-score trial-id)))
      (if (>= quality-score quality-threshold)
        (ok "quality-acceptable")
        (ok "quality-alert")))))

;; Generate comprehensive audit reports for regulatory compliance
(define-public (generate-audit-report 
  (trial-id uint) 
  (start-timestamp uint) 
  (end-timestamp uint) 
  (regulatory-body (string-ascii 100)))
  (let ((current-time (unwrap-panic (get-block-info? time (- block-height u1))))
        (report-id (+ (var-get report-counter) u1)))
    
    (asserts! (has-validation-permission tx-sender) ERR-INSUFFICIENT-PERMISSIONS)
    (asserts! (< start-timestamp end-timestamp) ERR-INVALID-TIMESTAMP)
    (asserts! (> (len regulatory-body) u2) ERR-INVALID-DATA)
    
    (let ((report-hash (generate-report-hash trial-id start-timestamp end-timestamp))
          (finding-count (count-findings trial-id start-timestamp end-timestamp)))
      
      (map-set audit-reports
        { report-id: report-id }
        {
          trial-id: trial-id,
          report-type: "compliance",
          start-timestamp: start-timestamp,
          end-timestamp: end-timestamp,
          generated-by: tx-sender,
          generation-time: current-time,
          report-hash: report-hash,
          regulatory-body: regulatory-body,
          finding-count: finding-count,
          status: "draft"
        })
      
      (var-set report-counter report-id)
      (ok report-id))))

;; Validate Electronic Data Capture (EDC) system integrity
(define-public (verify-source-system 
  (system-id (string-ascii 100)) 
  (system-name (string-ascii 200)) 
  (integration-hash (string-ascii 128)))
  (let ((current-time (unwrap-panic (get-block-info? time (- block-height u1))))
        (expiry-time (+ current-time u31536000))) ;; 1 year validity
    
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> (len system-id) u5) ERR-INVALID-DATA)
    (asserts! (> (len integration-hash) u20) ERR-INVALID-DATA)
    
    (map-set source-system-validations
      { system-id: system-id }
      {
        system-name: system-name,
        validation-criteria: "21CFR11-compliant-EDC",
        certified-by: tx-sender,
        certification-time: current-time,
        expiry-time: expiry-time,
        integration-hash: integration-hash,
        compliance-standards: (list "21CFR11" "ICH-GCP" "CDISC" "HL7-FHIR"),
        validation-status: "validated"
      })
    
    (ok true)))

;; Authorize validators for data verification
(define-public (authorize-validator 
  (validator principal) 
  (permissions (list 20 (string-ascii 50))))
  (let ((current-time (unwrap-panic (get-block-info? time (- block-height u1)))))
    
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> (len permissions) u0) ERR-INVALID-DATA)
    
    (map-set authorized-validators
      { validator: validator }
      {
        permissions: permissions,
        authorized-by: tx-sender,
        authorization-time: current-time,
        active: true
      })
    
    (ok true)))

;; Grant trial-specific data controller permissions
(define-public (grant-data-controller-permission 
  (trial-id uint) 
  (controller principal) 
  (role (string-ascii 50)) 
  (permissions (list 15 (string-ascii 50))))
  (let ((current-time (unwrap-panic (get-block-info? time (- block-height u1)))))
    
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> (len permissions) u0) ERR-INVALID-DATA)
    
    (map-set trial-data-controllers
      { trial-id: trial-id, controller: controller }
      {
        role: role,
        granted-by: tx-sender,
        granted-time: current-time,
        permissions: permissions,
        active: true
      })
    
    (ok true)))

;; Read-only functions

;; Get data source information
(define-read-only (get-data-source (source-id principal))
  (map-get? data-sources { source-id: source-id }))

;; Get trial data entry details
(define-read-only (get-trial-data-entry (trial-id uint) (entry-id uint))
  (map-get? trial-data-entries { trial-id: trial-id, entry-id: entry-id }))

;; Get validation rules for a trial
(define-read-only (get-validation-rules (trial-id uint) (rule-type (string-ascii 50)))
  (map-get? validation-rules { trial-id: trial-id, rule-type: rule-type }))

;; Get data anomaly details
(define-read-only (get-data-anomaly (anomaly-id uint))
  (map-get? data-anomalies { anomaly-id: anomaly-id }))

;; Get audit report information
(define-read-only (get-audit-report (report-id uint))
  (map-get? audit-reports { report-id: report-id }))

;; Check if address has validation permissions
(define-read-only (has-validation-permission (validator principal))
  (match (map-get? authorized-validators { validator: validator })
    validator-info (get active validator-info)
    false))

;; Check if address has data controller permissions for specific trial
(define-read-only (has-data-controller-permission (controller principal) (trial-id uint))
  (match (map-get? trial-data-controllers { trial-id: trial-id, controller: controller })
    controller-info (get active controller-info)
    false))

;; Get current entry counter
(define-read-only (get-entry-counter)
  (var-get entry-counter))

;; Get current anomaly counter
(define-read-only (get-anomaly-counter)
  (var-get anomaly-counter))

;; Get current report counter
(define-read-only (get-report-counter)
  (var-get report-counter))

;; Private helper functions

;; Calculate data quality score for a trial
(define-private (calculate-quality-score (trial-id uint))
  ;; Simplified quality calculation (in real implementation, would be more sophisticated)
  (let ((sample-score u85)) ;; Placeholder calculation
    sample-score))

;; Generate cryptographic hash for audit reports
(define-private (generate-report-hash (trial-id uint) (start-time uint) (end-time uint))
  ;; Simplified hash generation (in real implementation, would use proper cryptographic hashing)
  "audit-report-hash-placeholder")

;; Count findings in a time period for audit reports
(define-private (count-findings (trial-id uint) (start-time uint) (end-time uint))
  ;; Simplified finding count (in real implementation, would query anomalies in time range)
  u3)

;; Contract initialization
(begin
  (var-set validation-enabled true)
  (print "Data Validator contract initialized for clinical trial data management"))
