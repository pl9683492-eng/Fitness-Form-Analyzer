# Fitness Form Analyzer

A blockchain-based fitness form analysis system built on the Stacks blockchain using Clarity smart contracts. This project provides real-time workout form evaluation by analyzing body poses and comparing them against ideal form standards.

## Overview

The Fitness Form Analyzer leverages smart contracts to create a decentralized system for tracking and evaluating workout form. By using blockchain technology, users can maintain a transparent, immutable record of their fitness progress and form corrections.

## System Architecture

The system consists of two core smart contracts:

### 1. Pose Detector Contract (`pose-detector.clar`)
This contract handles the detection and storage of body pose data extracted from workout videos or real-time camera feeds.

**Key Features:**
- Extract and store joint angles from video frames
- Track body keypoints (shoulders, elbows, knees, hips, etc.)
- Record timestamp and session data
- Support multiple exercise types
- Store pose data for historical analysis

**Core Functionality:**
- Joint angle calculation and validation
- Keypoint coordinate storage
- Session management for workout tracking
- Data retrieval for analysis

### 2. Form Evaluator Contract (`form-evaluator.clar`)
This contract compares detected poses against ideal form standards and provides correction feedback.

**Key Features:**
- Define ideal form standards for various exercises
- Compare detected poses against ideal standards
- Calculate deviation scores
- Flag form errors and violations
- Provide detailed correction feedback
- Track improvement over time

**Core Functionality:**
- Form validation against exercise standards
- Error detection and classification
- Scoring system for form quality
- Historical performance tracking
- Personalized feedback generation

## Use Cases

1. **Personal Training**: Users can record their workouts and receive immediate feedback on form correctness
2. **Progress Tracking**: Maintain an immutable record of fitness journey and form improvements
3. **Remote Coaching**: Trainers can review client form data and provide targeted guidance
4. **Gamification**: Create challenges and competitions based on form quality scores
5. **Injury Prevention**: Early detection of poor form to prevent workout-related injuries

## Technical Stack

- **Blockchain**: Stacks (Bitcoin Layer)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest (TypeScript testing framework)

## Smart Contract Features

### Data Privacy
- User-controlled data storage
- Optional public/private session modes
- Secure keypoint data handling

### Transparency
- All form evaluations recorded on-chain
- Verifiable scoring algorithms
- Public audit trail of improvements

### Extensibility
- Support for multiple exercise types
- Customizable form standards
- Modular evaluation criteria

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Fitness-Form-Analyzer

# Install dependencies
npm install

# Run tests
npm test

# Check contract syntax
clarinet check
```

### Development Workflow

1. Write contracts in the `contracts/` directory
2. Create tests in the `tests/` directory
3. Run `clarinet check` to validate syntax
4. Run `npm test` to execute test suite
5. Deploy using Clarinet deployment plans

## Exercise Types Supported

The system can be configured to support various exercises including:
- Squats
- Deadlifts
- Bench Press
- Overhead Press
- Pull-ups
- Push-ups
- Lunges
- And more...

## Scoring System

Form quality is evaluated on a scale of 0-100:
- **90-100**: Excellent form
- **75-89**: Good form with minor adjustments needed
- **60-74**: Acceptable form with notable corrections required
- **Below 60**: Poor form - high risk of injury

## Data Structure

### Pose Data
- Joint angles (degrees)
- Keypoint coordinates (x, y, z)
- Timestamp
- Exercise type
- Session ID

### Evaluation Results
- Overall score
- Individual joint scores
- Error flags
- Correction recommendations
- Historical comparison

## Future Enhancements

- Integration with wearable devices
- AI-powered form prediction
- Social features for community challenges
- NFT badges for milestones
- Integration with fitness apps
- Multi-camera angle analysis

## Contributing

Contributions are welcome! Please follow the standard fork-and-pull request workflow.

## License

This project is open source and available under the MIT License.

## Support

For issues, questions, or suggestions, please open an issue in the GitHub repository.

---

Built with ❤️ for the fitness community on the Stacks blockchain.
