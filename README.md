
A secure, immutable legal document archive system built on the Stacks blockchain using Clarity smart contracts. LawVault provides tamper-proof storage for legal cases and documents with comprehensive access controls and audit trails.

## 🏛️ Overview

LawVault is designed for legal professionals, courts, and organizations that need to maintain immutable records of legal proceedings and documents. The system ensures document integrity, provides granular access controls, and maintains a complete audit trail of all activities.

## ✨ Key Features

### 🗂️ Case Management
- **Immutable Case Creation**: Create legal cases with unique identifiers
- **Multi-level Access Controls**: Public, Restricted, and Confidential access levels
- **Case Status Tracking**: Draft, Active, Sealed, and Archived states
- **Case Sealing**: Make cases permanently immutable when finalized

### 📄 Document Storage
- **Secure Hash-based Storage**: Documents identified by cryptographic hashes
- **Metadata Management**: Store document titles, types, and custom metadata
- **Evidence Marking**: Flag documents as legal evidence
- **Verification System**: Digital signature verification for document authenticity

### 🔐 Security & Access Control
- **Granular Permissions**: Grant read/write access per case and user
- **Owner-based Security**: Case creators maintain full control
- **Permission Inheritance**: Flexible access control hierarchy
- **Audit Logging**: Complete activity tracking for compliance

### 📊 Analytics & Reporting
- **Vault Statistics**: Track total cases and documents
- **Document Verification**: Check document existence and authenticity
- **Permission Queries**: View access rights for users and cases

## 🏗️ Architecture

### Smart Contract Structure

```
law-vault.clar (358 lines)
├── Constants & Error Codes
├── Data Variables (case/document counters)
├── Data Maps
│   ├── legal-cases (case information)
│   ├── legal-documents (document storage)
│   ├── document-hashes (uniqueness mapping)
│   ├── case-permissions (access control)
│   ├── document-signatures (verification)
│   └── audit-log (activity tracking)
├── Private Functions (validation & access control)
└── Public Functions (case & document operations)
```

### Data Models

#### Legal Case
```clarity
{
  case-number: string-ascii 50,
  case-title: string-utf8 200,
  court-jurisdiction: string-ascii 100,
  case-status: uint,
  access-level: uint,
  created-by: principal,
  created-at: uint,
  last-updated: uint,
  sealed-at: optional uint,
  document-count: uint,
  total-size: uint
}
```

#### Legal Document
```clarity
{
  case-id: uint,
  document-hash: buff 32,
  document-title: string-utf8 200,
  document-type: string-ascii 50,
  file-size: uint,
  uploaded-by: principal,
  uploaded-at: uint,
  access-level: uint,
  is-evidence: bool,
  verification-status: string-ascii 20,
  metadata: string-utf8 500
}
```

## 🚀 Getting Started

### Prerequisites
- [Clarinet CLI](https://github.com/hirosystems/clarinet) installed
- Node.js (for testing)

### Installation

1. Clone the project:
```bash
git clone <repository-url>
cd LawVault
```

2. Install dependencies:
```bash
npm install
```

3. Verify contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## 🎯 Usage Examples

### Creating a Legal Case

```clarity
(contract-call? .law-vault create-case 
  "CV-2024-001" 
  u"Smith vs. Jones Contract Dispute" 
  "Superior Court of California" 
  u1) ;; Restricted access
```

### Uploading a Document

```clarity
(contract-call? .law-vault upload-document 
  u1 ;; case-id
  0x1234567890abcdef... ;; document hash
  u"Signed Contract Agreement"
  "contract"
  u2048 ;; file size
  u1 ;; restricted access
  true ;; is evidence
  u"Original signed contract between parties")
```

### Granting Case Access

```clarity
(contract-call? .law-vault grant-case-access 
  u1 ;; case-id
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM ;; user principal
  true ;; can read
  false) ;; cannot write
```

### Sealing a Case

```clarity
(contract-call? .law-vault seal-case u1)
```

## 📋 API Reference

### Public Functions

#### Case Management
- `create-case(case-number, case-title, court-jurisdiction, access-level) -> uint`
- `seal-case(case-id) -> bool`
- `grant-case-access(case-id, user, can-read, can-write) -> bool`

#### Document Operations
- `upload-document(case-id, document-hash, title, type, file-size, access-level, is-evidence, metadata) -> uint`
- `verify-document(document-id, signature-hash, signer-role) -> bool`

#### Read-Only Functions
- `get-case(case-id) -> case-data`
- `get-document(document-id) -> document-data`
- `verify-document-hash(hash) -> bool`
- `get-vault-stats() -> statistics`
- `get-document-signature(document-id, signer) -> signature-data`
- `get-case-permissions(case-id, user) -> permissions`

## 🔒 Security Features

### Access Control Matrix

| User Type | Create Case | Upload Document | Seal Case | Grant Access |
|-----------|-------------|-----------------|-----------|--------------|
| Case Owner | ✅ | ✅ | ✅ | ✅ |
| Contract Owner | ✅ | ✅ | ✅ | ✅ |
| Authorized User | ❌ | ✅* | ❌ | ❌ |
| Public User | ❌ | ❌ | ❌ | ❌ |

*Only if granted write permissions

### Error Codes

- `u100`: Not authorized
- `u101`: Document not found
- `u102`: Case not found
- `u103`: Invalid document hash
- `u104`: Document already exists
- `u105`: Case already exists
- `u106`: Invalid status
- `u107`: Case is sealed
- `u108`: Insufficient permissions

## 🧪 Testing

Run the test suite:

```bash
npm test
```

The test suite covers:
- Case creation and management
- Document upload and verification
- Access control validation
- Error handling
- Edge cases and security scenarios

## 📈 Monitoring & Analytics

### Vault Statistics
Track system-wide metrics:
- Total cases created
- Total documents stored
- Next available IDs
- Storage utilization

### Audit Trail
Every action in the system is logged with:
- Action type
- Performing user
- Timestamp
- Additional details

## 🛠️ Development

### Project Structure
```
LawVault/
├── contracts/
│   └── law-vault.clar       # Main smart contract
├── tests/
│   └── law-vault.test.ts    # Test suite
├── settings/
│   ├── Devnet.toml          # Development network config
│   ├── Testnet.toml         # Test network config
│   └── Mainnet.toml         # Main network config
├── docs/                    # Documentation
├── Clarinet.toml            # Project configuration
├── package.json             # Dependencies
└── README.md               # This file
```

### Contributing
1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🤝 Support

For support, questions, or contributions:
- Open an issue on GitHub
- Contact the development team
- Review the documentation

## 🔄 Roadmap

### Phase 1 (Current)
- ✅ Core contract implementation
- ✅ Basic case and document management
- ✅ Access control system

### Phase 2 (Upcoming)
- 🔲 Web interface integration
- 🔲 File encryption support
- 🔲 Multi-signature verification

### Phase 3 (Future)
- 🔲 Cross-chain document verification
- 🔲 AI-powered document analysis
- 🔲 Integration with legal databases

---

**LawVault** - Securing legal documents on the blockchain for a more transparent and trustworthy legal system.