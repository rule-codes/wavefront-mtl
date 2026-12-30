# wavefront-mtl

Not affiliated with or endorsed by Wavefront Technologies.

MTL, the material libraries that OBJ files name, read and written.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/wavefront-mtl", branch: "main")`
- `.product(name: "Wavefront MTL", package: "wavefront-mtl")`

## Products

- `Wavefront MTL` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Wavefront_MTL

- `Wavefront.MTL` (enum)
- `Wavefront.MTL.Color` (enum)
- `Wavefront.MTL.File` (struct)
- `Wavefront.MTL.File.Error` (struct)
- `Wavefront.MTL.File.Error.Reason` (enum)
- `Wavefront.MTL.Map` (struct)
- `Wavefront.MTL.Map.Channel` (enum)
- `Wavefront.MTL.Map.Option` (struct)
- `Wavefront.MTL.Map.Option.Name` (enum)
- `Wavefront.MTL.Material` (struct)
- `Wavefront.MTL.Statement` (enum)

## Notice

The format is described in "Material Library File (.mtl)", in File Formats 4.2 by Alias|Wavefront, 1995. This package was written from general knowledge of the format, without a copy of that document at hand; its title page was not seen. `Ke` and `map_Ke`, the light that a material gives off, are a later custom of other programs, not part of that description. Statements that are not read, such as `Tr` and `map_aat`, are kept as text.
