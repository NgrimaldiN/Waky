# Training Data

This directory contains audio samples for training the shower sound classifier.

## Directory Structure

```
TrainingData/
├── shower/         # Shower sound recordings
│   ├── shower_01.m4a
│   ├── shower_02.m4a
│   └── ...
│
└── background/     # Background noise (non-shower sounds)
    ├── silence_01.m4a
    ├── talking_01.m4a
    ├── music_01.m4a
    └── ...
```

## Recording Guidelines

### Shower Sounds (10+ clips recommended)
- Record your actual shower running
- Each clip should be 5-15 seconds long
- Record from the position where your phone would normally be
- Vary the distance slightly between recordings
- Include some with bathroom door open/closed

### Background Noise (10+ clips recommended)
- Silence/room tone
- Talking/conversation
- Music playing
- TV/radio
- Kitchen sounds
- Traffic noise
- Any other common household sounds

## Recording Tips

1. Use Voice Memos app on iPhone
2. Export in .m4a format
3. Place files in appropriate subdirectory
4. File names don't matter, just the folder organization

## Training Instructions

1. Open Create ML (in Xcode: Open Developer Tool → Create ML)
2. Create new Sound Classification project
3. Drag this `TrainingData` folder to the training data area
4. Click "Train"
5. Evaluate results (aim for >90% accuracy)
6. Export as `ShowerSoundClassifier.mlmodel`
7. Move to `Waky/ML/ShowerSoundClassifier.mlmodel`
