## Overview

This PR introduces a dual-contract system for managing technical debt and feature extraction in Clarity smart contracts. The implementation provides developers with tools to quantify debt accumulation over time and systematically extract features from monolithic architectures.

## Changes

### New Contracts

#### tech-debt-interest-calculator.clar (212 lines)
A comprehensive technical debt tracking system that calculates compounding costs over time.

**Features:**
- **Debt Registration**: Register technical debt items with title, description, initial cost, category, and optional custom interest rates
- **Compounding Interest**: Automatically calculates growing debt cost using configurable interest rates (default 5%)
- **Historical Tracking**: Records debt snapshots at any block height for trend analysis
- **Debt Resolution**: Mark items as resolved to stop interest accumulation
- **User Management**: Each user maintains their own debt portfolio with complete ownership control
- **Global Rate Control**: Contract owner can adjust the global interest rate

**Key Functions:**
- `register-debt`: Create new debt items with categorization
- `calculate-current-cost`: Real-time cost calculation with compound interest
- `resolve-debt`: Mark debt as paid/resolved
- `record-debt-snapshot`: Capture cost at specific block heights
- `get-total-unresolved-debt`: Sum all active debt for a user
- `update-global-rate`: Admin function to adjust interest rates

**Data Structures:**
- Debt records with owner, timestamps, costs, and categories
- Historical snapshots mapping debt ID and block height to accumulated costs
- Per-user debt lists (max 200 items per user)

#### surgical-extracto-knife.clar (309 lines)
A systematic feature extraction planner designed to help teams safely extract features from monolithic systems.

**Features:**
- **Feature Registration**: Define extraction targets with risk levels (low, medium, high, critical)
- **Dependency Mapping**: Track blocking and non-blocking dependencies between features
- **Milestone Planning**: Break extractions into trackable milestones with progress calculation
- **Status Management**: Five-stage workflow (planned → in-progress → testing → completed → rolled-back)
- **Rollback Safety**: Built-in rollback mechanism with reason tracking
- **Effort Tracking**: Compare estimated vs actual effort for continuous improvement

**Key Functions:**
- `register-feature`: Create feature extraction plans with risk assessment
- `add-dependency`: Map feature dependencies with blocking flags
- `create-milestone`: Define extraction checkpoints
- `start-extraction`: Begin the extraction process
- `complete-milestone`: Mark milestones as done
- `calculate-progress`: Automatic progress percentage based on completed milestones
- `rollback-extraction`: Safe rollback with reason documentation

**Data Structures:**
- Feature records with ownership, status, risk level, and timing data
- Dependency mappings between features
- Milestone tracking with completion status
- Rollback audit trail

### Configuration Updates

- **Clarinet.toml**: Added both contracts with their respective test files
- **Package.json**: Unchanged, using existing vitest configuration

## Technical Details

- **Language**: Clarity smart contracts (.clar)
- **Block Height**: Uses `stacks-block-height` for all timestamp tracking
- **Interest Rate**: Basis points (500 = 5%)
- **Period Calculation**: ~144 blocks per day
- **List Limits**: 200 debts per user, 100 features per user, 50 milestones per feature
- **Error Handling**: Comprehensive error codes for all validation failures

## Testing

Both contracts include TypeScript test scaffolding. Run tests with:

```bash
npm install
npm test
```

## Security Considerations

- **Ownership Checks**: All mutation operations verify caller is the resource owner
- **Input Validation**: Interest rates capped at 100%, risk levels bounded, amounts validated
- **No Cross-Contract Calls**: Isolated contracts with no trait dependencies
- **Immutable History**: Historical snapshots cannot be modified once recorded

## Use Cases

### Technical Debt Calculator
- Quarterly technical debt audits
- Stakeholder impact visualization
- Sprint planning debt prioritization
- Cost-benefit analysis for refactoring investments

### Feature Extractor
- Microservices migration planning
- Legacy system modernization
- Risk-managed decomposition
- Post-extraction validation

## Future Enhancements

Potential additions for future iterations:
- Batch operations for multiple debt items
- Advanced analytics and reporting functions
- Notification system for high-risk extractions
- Integration with external project management tools

## Migration Notes

Both contracts start fresh with no data. Users must:
1. Register technical debt items manually
2. Set appropriate interest rates per organizational policy
3. Define feature extraction plans before beginning work
4. Establish milestone checkpoints for tracking

## Documentation

Comprehensive README.md included with:
- Getting started guide
- Usage examples
- Project structure
- Development workflow
