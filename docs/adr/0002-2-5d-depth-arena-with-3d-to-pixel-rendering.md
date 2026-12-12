# 0002: 2.5D Depth Arena with Deferred 3D-to-Pixel Rendering

Status: accepted

DumbMartial uses a **2.5D depth Arena** (lateral + depth movement and flanking) with 3D humanoid Fighters, targeting a stylized **3D-pixel-pseudo-2D** aesthetic. However, the **Whitebox Prototype runs at native crisp resolution**, deferring the low-resolution pixel `SubViewport` pass until spatial readability and combat pacing are validated.

## Considered Options

- **Pure 2D side-scrolling lane**: Rejected because it underutilizes 3D character models and eliminates depth sidestepping, flanking, and 3D spatial spectacle.
- **Enabling 320×180 pixelization on Day 0**: Rejected because aggressive downsampling during whitebox testing obscures limb reach, silhouette timing, and hit attribution.

## Consequences

- Whitebox levels and Fighters must support depth-axis positioning (`X` and `Z`) and readable camera angles from Day 0.
- The pixelization shader (`SubViewport` + quantized lighting + edge outline) is layered on later as a toggleable presentation pass without distorting core hit detection.
