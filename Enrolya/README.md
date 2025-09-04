# Enrolya Smart Contract

A comprehensive Clarity smart contract for managing academic semesters with student enrollments on the Stacks blockchain.

## Overview
Enrolya is a decentralized academic management system that allows:
- Creation and management of academic semesters
- Student enrollment with credit hour tracking
- Real-time semester statistics and monitoring
- Automated semester lifecycle management

## Features

- **Semester Management**: Create, monitor, and conclude academic semesters
- **Student Enrollment**: Register for courses with credit hour validation
- **Credit Tracking**: Monitor individual and semester-wide credit accumulation
- **Batch Operations**: Efficient multi-course enrollment
- **Access Control**: Dean-only administrative functions
- **Real-time Statistics**: Live semester analytics and reporting

## Contract Architecture

### Core Components

1. **Semester Management**: Tracks semester lifecycle, duration, and status
2. **Student Enrollments**: Maps students to semesters with credit hours
3. **Credit System**: Maintains credit hour balances per student/semester
4. **Administrative Controls**: Dean-only functions for system management

### Data Structures

#### Semesters Map
```clarity
{
  start-height: uint,      // Block height when semester starts
  end-height: uint,        // Block height when semester ends
  total-credits: uint,     // Total credits enrolled across all students
  is-ongoing: bool,        // Current semester status
  student-count: uint      // Number of enrolled students
}
```

#### Student Enrollments Map
```clarity
{
  credit-hours: uint,      // Credits enrolled by student
  enrollment-time: uint,   // Block height of enrollment
  is-enrolled: bool        // Enrollment status
}
```

## Constants and Error Codes

| Error Code | Constant | Description |
|------------|----------|-------------|
| u100 | ERR-NOT-DEAN | Only academy dean can perform this action |
| u101 | ERR-INVALID-SEMESTER | Semester does not exist |
| u102 | ERR-SEMESTER-NOT-ONGOING | Semester is not currently active |
| u103 | ERR-INSUFFICIENT-CREDITS | Not enough credits available |
| u104 | ERR-ENROLLMENT-NOT-FOUND | Student enrollment not found |
| u105 | ERR-INVALID-CREDIT-HOURS | Invalid credit hour amount |
| u106 | ERR-SEMESTER-ALREADY-STARTED | Semester already exists |
| u107 | ERR-INVALID-SEMESTER-LENGTH | Invalid semester duration |

## Public Functions

### Administrative Functions (Dean Only)

#### `initialize-academy()`
Initializes the academy with the first semester.
- **Access**: Dean only
- **Returns**: `(ok uint)` - First semester ID

#### `begin-semester(semester: uint, duration: uint)`
Creates a new academic semester.
- **Parameters**:
  - `semester`: Unique semester identifier
  - `duration`: Semester length in blocks
- **Access**: Dean only
- **Returns**: `(ok uint)` - Semester ID

#### `conclude-semester()`
Ends the current semester and marks it as completed.
- **Access**: Dean only
- **Returns**: `(ok uint)` - Concluded semester ID

#### `set-semester-length(new-length: uint)`
Updates the default semester length.
- **Parameters**:
  - `new-length`: New semester duration in blocks
- **Access**: Dean only
- **Returns**: `(ok uint)` - New semester length

### Student Functions

#### `enroll-courses(credit-hours: uint)`
Enrolls student in the current semester with specified credit hours.
- **Parameters**:
  - `credit-hours`: Number of credit hours to enroll
- **Access**: Any user
- **Returns**: `(ok uint)` - Enrolled credit hours

#### `batch-enroll-courses(course-credits: (list 100 uint))`
Efficiently enrolls in multiple courses at once.
- **Parameters**:
  - `course-credits`: List of credit hours for each course
- **Access**: Any user
- **Returns**: `(ok uint)` - Total enrolled credit hours

#### `withdraw-enrollment()`
Withdraws student from current semester.
- **Access**: Enrolled students only
- **Returns**: `(ok uint)` - Withdrawn credit hours

## Read-Only Functions

### Basic Information

#### `get-current-semester()`
Returns the current active semester ID.
- **Returns**: `uint` - Current semester ID

#### `get-semester-length()`
Returns the default semester length in blocks.
- **Returns**: `uint` - Semester length

### Semester Data

#### `get-semester-info(semester: uint)`
Retrieves complete semester information.
- **Parameters**:
  - `semester`: Semester ID
- **Returns**: `(optional {...})` - Semester details or none

#### `get-semester-stats(semester: uint)`
Returns comprehensive semester statistics.
- **Parameters**:
  - `semester`: Semester ID
- **Returns**: `(response {...} uint)` - Detailed stats or error

#### `is-semester-ongoing(semester: uint)`
Checks if a semester is currently active.
- **Parameters**:
  - `semester`: Semester ID
- **Returns**: `bool` - Active status

### Student Data

#### `get-student-enrollment(semester: uint, student: principal)`
Gets student's enrollment details for a specific semester.
- **Parameters**:
  - `semester`: Semester ID
  - `student`: Student's principal address
- **Returns**: `(optional {...})` - Enrollment details or none

#### `get-student-semester-credits(semester: uint, student: principal)`
Returns total credits enrolled by student in semester.
- **Parameters**:
  - `semester`: Semester ID
  - `student`: Student's principal address
- **Returns**: `uint` - Total credit hours

#### `has-student-enrolled(semester: uint, student: principal)`
Checks if student is enrolled in semester.
- **Parameters**:
  - `semester`: Semester ID
  - `student`: Student's principal address
- **Returns**: `bool` - Enrollment status

## Usage Examples

### Initialize Academy
```clarity
;; Dean initializes the academy
(contract-call? .knowledge-academy initialize-academy)
```

### Start New Semester
```clarity
;; Dean starts semester 2 for 1000 blocks
(contract-call? .knowledge-academy begin-semester u2 u1000)
```

### Student Enrollment
```clarity
;; Student enrolls in 15 credit hours
(contract-call? .knowledge-academy enroll-courses u15)

;; Batch enroll in multiple courses
(contract-call? .knowledge-academy batch-enroll-courses (list u3 u4 u3 u5))
```

### Query Information
```clarity
;; Get current semester
(contract-call? .knowledge-academy get-current-semester)

;; Check semester statistics
(contract-call? .knowledge-academy get-semester-stats u1)

;; Check student enrollment
(contract-call? .knowledge-academy get-student-enrollment u1 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)
```

## Block Time Considerations

- **Default Semester Length**: 144 blocks (~24 hours)
- **Block Time**: Approximately 10 minutes per block on Stacks
- **Semester Duration**: Configurable by dean, measured in blocks

## Security Features

1. **Access Control**: Critical functions restricted to academy dean
2. **Input Validation**: All inputs validated for correctness
3. **State Consistency**: Proper state management prevents data corruption
4. **Error Handling**: Comprehensive error reporting with specific codes

## Deployment

1. Deploy the contract to Stacks blockchain
2. The deploying address becomes the academy dean
3. Call `initialize-academy()` to create the first semester
4. Students can begin enrolling once semester is active

## Development

### Prerequisites
- Clarity CLI tools
- Stacks blockchain access
- Understanding of Clarity smart contract language

### Testing
```bash
# Run contract tests
clarinet test

# Check contract syntax
clarinet check
```

### Deployment
```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request