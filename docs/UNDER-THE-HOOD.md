# Under the hood

## Rebuilding the ROM

The image is not distributed. With yours in the root as `alpharoid.rom` (32,768 bytes, sha1 `97e7d0ee40c7d6ce1a8edf7b06e5014e6745cfda`):

    make comprueba    # the sha256 of the dump
    make              # the listing, the byte for byte rebuild and the checks
    make test         # the tests (the ones on the game need gcc and an MSX BIOS)
    make web          # the pages, with Jekyll

The listing, the names and the comments are in Spanish.

## The figures

| | |
|---|---|
| bytes | 32,768 |
| of which, code | 17,015 |
| and data, named | 15,753 |
| unidentified bytes | 0 |
| instructions | 8,964 |
| commented instructions | 4,593 (51.2%) |
| routines and labels | 778 |

## The checks

Over the whole game, against what is worked out from the ROM:

- the background, at 50,490 moments of the flight: **0 squares of difference**;
- 23,457 robots from the fights: **0 different**;
- the 391 blows given and the 18 received take what the formula says.

The pace is measured on our emulator, not on an MSX. On a real machine, the fight might go a little slower.

## Written with a compiler

*A guess of ours:* the program was not written by hand in assembler. The variables have fixed places, the parameters always go through the same registers, there is a library for multiplying and dividing at the end, and even jumps to the next instruction.

## The chance is not chance

It is a count that starts at zero on each round. **Same keys, same game.**

## The memory

| Zone | What is there |
|---|---|
| 0xE00E | twenty shots |
| 0xE0FE | twenty-nine enemies |
| 0xE396 | the count that acts as chance |
| 0xE398 | the energy |
| 0xE3A1 | the round |
| 0xE3A2 | the lives |
| 0xE3A3 | the points |
| 0xE3AA | the items |
| 0xE3F6 | a copy of the background |
| 0xE8F7 | the opponent's energy |
