# Local Power Bar

A lightweight power indicator for Factorio, inspired by classic
real-time strategy games such as Command & Conquer: Red Alert.

## Educational Purpose

This mod also serves as a learning template for Factorio modding.

The Lua source code contains detailed comments explaining how
individual functions work, why certain calculations are necessary,
and how different parts of the mod interact with each other.

The goal is to help beginners understand the code rather than
simply copy and paste it.

Feel free to experiment, modify the code, break things, fix them
and learn from the results.

The source code comments are currently written in German.
## How to Read the Indicator

The power indicator displays the status of the local
electric network near your character or remote view position.

- **Green:** Power generation exceeds current demand.
- **Yellow:** Power generation is at or below current demand.
- **Red:** Power generation covers less than 25% of demand.
- **White marker:** Current power demand.
- **Blue bar:** Current accumulator charge level.

The distance between the white marker and the top of
the green bar represents the available power reserve.

Accumulator discharge is intentionally excluded from
the generation calculation.

This allows you to identify power shortages even when
accumulators are temporarily maintaining the power supply.

## Features

- Vertical power indicator
- Dynamic power demand marker
- Color-coded power availability
- Separate accumulator charge indicator
- Automatic local electric network detection
- Configurable GUI position
- Optional background
- Remote view support
- Configurable update intervals
- Independent icon positioning
- No additional buildings or research required

## Requirements

- Factorio 2.1 or later within the 2.1 series

## License

This project is released under The Unlicense.

You are free to use, modify, redistribute and incorporate this
code into your own projects.

Attribution is appreciated but not required.



## AI-Assisted Development

This mod was developed with some assistance from ChatGPT.

While working on this project, I wanted to understand what
each part of the code does, why it is needed, and what happens
when individual values or functions are changed.

For this reason, I asked ChatGPT to explain the code during
development and include educational comments directly in
the Lua source files.

The idea was not only to create a working mod, but also to
learn more about Lua programming and Factorio's modding API
along the way.

I decided to share this project as a learning resource so
that others can benefit from these explanations as well.
