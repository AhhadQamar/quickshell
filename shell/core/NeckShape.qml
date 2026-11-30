// The bar and the open stage as ONE outline: bar, concave fillets, stage.
// Set stageW / stageH / centerX; stageH may overshoot or go slightly negative.
import QtQuick
import QtQuick.Shapes
import qs.core

Shape {
    id: root

    property real stageW: 0
    property real stageH: 0
    property real centerX: width / 2
    // A tab is the same shape with smaller curves
    property real neckRadius: Tokens.neckR
    property real cornerRadius: Tokens.stageR

    // Stage edges, kept so the fillets always stay on the bar's straight edge.
    readonly property real margin: Tokens.barR + neckRadius
    readonly property real x0: Math.max(margin, Math.min(width - margin - stageW, centerX - stageW / 2))
    readonly property real x1: x0 + stageW
    readonly property real ph: Math.max(0, stageH)
    // fillet + bottom corner must fit in the height, or the side line folds back
    readonly property real f: Math.min(neckRadius, ph * 0.5)
    readonly property real b: Math.max(0.01, Math.min(cornerRadius, ph - f, stageW / 2))

    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        id: sp

        readonly property real e: 0.5
        readonly property real w: root.width
        readonly property real r: Tokens.barR
        readonly property real bh: Tokens.barH

        fillColor: Tokens.surface
        strokeColor: Tokens.outline
        strokeWidth: 1

        startX: sp.r
        startY: sp.e

        PathLine { x: sp.w - sp.r; y: sp.e }
        PathArc { x: sp.w - sp.e; y: sp.r; radiusX: sp.r; radiusY: sp.r; direction: PathArc.Clockwise }
        PathLine { x: sp.w - sp.e; y: sp.bh - sp.r }
        PathArc { x: sp.w - sp.r; y: sp.bh - sp.e; radiusX: sp.r; radiusY: sp.r; direction: PathArc.Clockwise }
        PathLine { x: root.x1 + root.f; y: sp.bh - sp.e }
        PathQuad { x: root.x1; y: sp.bh - sp.e + root.f; controlX: root.x1; controlY: sp.bh - sp.e }
        PathLine { x: root.x1; y: sp.bh + root.ph - root.b }
        PathArc { x: root.x1 - root.b; y: sp.bh + root.ph; radiusX: root.b; radiusY: root.b; direction: PathArc.Clockwise }
        PathLine { x: root.x0 + root.b; y: sp.bh + root.ph }
        PathArc { x: root.x0; y: sp.bh + root.ph - root.b; radiusX: root.b; radiusY: root.b; direction: PathArc.Clockwise }
        PathLine { x: root.x0; y: sp.bh - sp.e + root.f }
        PathQuad { x: root.x0 - root.f; y: sp.bh - sp.e; controlX: root.x0; controlY: sp.bh - sp.e }
        PathLine { x: sp.r; y: sp.bh - sp.e }
        PathArc { x: sp.e; y: sp.bh - sp.r; radiusX: sp.r; radiusY: sp.r; direction: PathArc.Clockwise }
        PathLine { x: sp.e; y: sp.r }
        PathArc { x: sp.r; y: sp.e; radiusX: sp.r; radiusY: sp.r; direction: PathArc.Clockwise }
    }
}
