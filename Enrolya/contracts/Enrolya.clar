;; Enrolya Smart Contract
;; A contract for managing academic semesters with student enrollments

;; Error constants
(define-constant ERR-NOT-DEAN (err u100))
(define-constant ERR-INVALID-SEMESTER (err u101))
(define-constant ERR-SEMESTER-NOT-ONGOING (err u102))
(define-constant ERR-INSUFFICIENT-CREDITS (err u103))
(define-constant ERR-ENROLLMENT-NOT-FOUND (err u104))
(define-constant ERR-INVALID-CREDIT-HOURS (err u105))
(define-constant ERR-SEMESTER-ALREADY-STARTED (err u106))
(define-constant ERR-INVALID-SEMESTER-LENGTH (err u107))

;; Academy dean
(define-constant ACADEMY-DEAN tx-sender)

;; Data variables
(define-data-var current-semester uint u0)
(define-data-var semester-length uint u144) ;; Default 144 blocks (~24 hours)

;; Data maps
(define-map semesters
  uint
  {
    start-height: uint,
    end-height: uint,
    total-credits: uint,
    is-ongoing: bool,
    student-count: uint
  }
)

(define-map student-enrollments
  {semester: uint, student: principal}
  {
    credit-hours: uint,
    enrollment-time: uint,
    is-enrolled: bool
  }
)

(define-map student-semester-credits
  {semester: uint, student: principal}
  uint
)

(define-map semester-students
  uint
  (list 1000 principal)
)

;; Read-only functions

;; Get current semester information
(define-read-only (get-current-semester)
  (var-get current-semester)
)

;; Get semester details
(define-read-only (get-semester-info (semester uint))
  (map-get? semesters semester)
)

;; Get student enrollment for specific semester
(define-read-only (get-student-enrollment (semester uint) (student principal))
  (map-get? student-enrollments {semester: semester, student: student})
)

;; Get student total credits for semester
(define-read-only (get-student-semester-credits (semester uint) (student principal))
  (default-to u0 (map-get? student-semester-credits {semester: semester, student: student}))
)

;; Check if semester is ongoing
(define-read-only (is-semester-ongoing (semester uint))
  (match (map-get? semesters semester)
    semester-data
    (and 
      (get is-ongoing semester-data)
      (>= stacks-block-height (get start-height semester-data))
      (<= stacks-block-height (get end-height semester-data))
    )
    false
  )
)

;; Get semester length
(define-read-only (get-semester-length)
  (var-get semester-length)
)

;; Check if student enrolled in semester
(define-read-only (has-student-enrolled (semester uint) (student principal))
  (is-some (map-get? student-enrollments {semester: semester, student: student}))
)

;; Public functions

;; Begin a new semester
(define-public (begin-semester (semester uint) (duration uint))
  (begin
    (asserts! (is-eq tx-sender ACADEMY-DEAN) ERR-NOT-DEAN)
    (asserts! (> duration u0) ERR-INVALID-SEMESTER-LENGTH)
    (asserts! (is-none (map-get? semesters semester)) ERR-SEMESTER-ALREADY-STARTED)
    
    (let ((start-height stacks-block-height)
          (end-height (+ stacks-block-height duration)))
      
      (map-set semesters semester
        {
          start-height: start-height,
          end-height: end-height,
          total-credits: u0,
          is-ongoing: true,
          student-count: u0
        }
      )
      
      (var-set current-semester semester)
      (ok semester)
    )
  )
)

;; Enroll in current semester with credit hours
(define-public (enroll-courses (credit-hours uint))
  (let ((current-semester-id (var-get current-semester)))
    (begin
      (asserts! (> credit-hours u0) ERR-INVALID-CREDIT-HOURS)
      (asserts! (is-semester-ongoing current-semester-id) ERR-SEMESTER-NOT-ONGOING)
      
      (let ((existing-enrollment (map-get? student-enrollments {semester: current-semester-id, student: tx-sender}))
            (current-credits (get-student-semester-credits current-semester-id tx-sender))
            (semester-data (unwrap! (map-get? semesters current-semester-id) ERR-INVALID-SEMESTER)))
        
        ;; Update student enrollment
        (map-set student-enrollments 
          {semester: current-semester-id, student: tx-sender}
          {
            credit-hours: credit-hours,
            enrollment-time: stacks-block-height,
            is-enrolled: true
          }
        )
        
        ;; Update student semester credits
        (map-set student-semester-credits
          {semester: current-semester-id, student: tx-sender}
          (+ current-credits credit-hours)
        )
        
        ;; Update semester data
        (map-set semesters current-semester-id
          (merge semester-data
            {
              total-credits: (+ (get total-credits semester-data) credit-hours),
              student-count: (if (is-none existing-enrollment)
                            (+ (get student-count semester-data) u1)
                            (get student-count semester-data))
            }
          )
        )
        
        (ok credit-hours)
      )
    )
  )
)

;; Withdraw from current semester
(define-public (withdraw-enrollment)
  (let ((current-semester-id (var-get current-semester)))
    (begin
      (asserts! (is-semester-ongoing current-semester-id) ERR-SEMESTER-NOT-ONGOING)
      
      (let ((student-enrollment (unwrap! (map-get? student-enrollments {semester: current-semester-id, student: tx-sender}) ERR-ENROLLMENT-NOT-FOUND))
            (semester-data (unwrap! (map-get? semesters current-semester-id) ERR-INVALID-SEMESTER))
            (enrolled-credits (get credit-hours student-enrollment)))
        
        ;; Remove student enrollment
        (map-delete student-enrollments {semester: current-semester-id, student: tx-sender})
        
        ;; Update semester data
        (map-set semesters current-semester-id
          (merge semester-data
            {
              total-credits: (- (get total-credits semester-data) enrolled-credits),
              student-count: (- (get student-count semester-data) u1)
            }
          )
        )
        
        (ok enrolled-credits)
      )
    )
  )
)

;; Conclude current semester and prepare for next
(define-public (conclude-semester)
  (begin
    (asserts! (is-eq tx-sender ACADEMY-DEAN) ERR-NOT-DEAN)
    
    (let ((current-semester-id (var-get current-semester))
          (semester-data (unwrap! (map-get? semesters current-semester-id) ERR-INVALID-SEMESTER)))
      
      ;; Mark current semester as not ongoing
      (map-set semesters current-semester-id
        (merge semester-data {is-ongoing: false})
      )
      
      (ok current-semester-id)
    )
  )
)

;; Update semester length (only dean)
(define-public (set-semester-length (new-length uint))
  (begin
    (asserts! (is-eq tx-sender ACADEMY-DEAN) ERR-NOT-DEAN)
    (asserts! (> new-length u0) ERR-INVALID-SEMESTER-LENGTH)
    
    (var-set semester-length new-length)
    (ok new-length)
  )
)

;; Batch enroll in multiple courses (efficient enrollment)
(define-public (batch-enroll-courses (course-credits (list 100 uint)))
  (let ((current-semester-id (var-get current-semester)))
    (begin
      (asserts! (is-semester-ongoing current-semester-id) ERR-SEMESTER-NOT-ONGOING)
      
      (let ((total-credits (fold + course-credits u0)))
        (asserts! (> total-credits u0) ERR-INVALID-CREDIT-HOURS)
        
        ;; Enroll in all courses with combined credits
        (enroll-courses total-credits)
      )
    )
  )
)

;; Get semester academic statistics
(define-read-only (get-semester-stats (semester uint))
  (match (map-get? semesters semester)
    semester-data
    (ok {
      semester: semester,
      start-height: (get start-height semester-data),
      end-height: (get end-height semester-data),
      total-credits: (get total-credits semester-data),
      student-count: (get student-count semester-data),
      is-ongoing: (get is-ongoing semester-data),
      blocks-until-finals: (if (get is-ongoing semester-data)
                         (if (> (get end-height semester-data) stacks-block-height)
                           (- (get end-height semester-data) stacks-block-height)
                           u0)
                         u0)
    })
    ERR-INVALID-SEMESTER
  )
)

;; Initialize academy with first semester
(define-public (initialize-academy)
  (begin
    (asserts! (is-eq tx-sender ACADEMY-DEAN) ERR-NOT-DEAN)
    (asserts! (is-eq (var-get current-semester) u0) ERR-SEMESTER-ALREADY-STARTED)
    
    (begin-semester u1 (var-get semester-length))
  )
)