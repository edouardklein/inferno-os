// Port of the shipped Clock, composed with the public TSX Box and Shape
// widgets. Subject to the Lucent Public License 1.02. The clock math (local
// time, radial layout) stays native here; composition uses the same public
// components as portable apps instead of private draw entry points.
import * as Surface from "kryon/host/surface";
import * as GuestTime from "taijios_time";
import * as Math from "std/math";
import { Box } from "kryon/tsx/box";
import { Circle, Shape } from "kryon/tsx/shape";
import { Session } from "kryon/session";
import { TreeRootBounds } from "kryon/tree";
import { Vector2 } from "kryon/geometry";

function LocalMinute(): s64 {
    let day = GuestTime.LocalSeconds() % s64(86400);
    if (day < s64(0)) { day += s64(86400); }
    return day / s64(60);
}

function RadialPoint(center: Vector2, radius: float32, steps: s64): Vector2 {
    const radians = float64(steps) * 0.10471975511965977;
    return {x: center.x + radius * float32(Math.Sin(radians)),
            y: center.y - radius * float32(Math.Cos(radians))};
}

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    const bounds = TreeRootBounds(session);
    const center: Vector2 = {x: bounds.x + bounds.width / 2.0,
        y: bounds.y + bounds.height / 2.0};
    const diameter = bounds.width < bounds.height ? bounds.width : bounds.height;
    const radius = diameter / 2.0 - 8.0;
    Box({session: session, props: {key: u64(1), bounds: bounds,
        fill: {r: u8(213), g: u8(255), b: u8(255), a: u8(255)}}});
    if (radius <= 0.0) { return; }

    for (let tick: s64 = s64(0); tick < s64(12); tick += s64(1)) {
        Circle({session: session, props: {key: u64(tick + s64(2)),
            center: RadialPoint(center, radius, tick * s64(5)), radius: 2.0,
            fill: {r: u8(0), g: u8(0), b: u8(255), a: u8(255)}}});
    }
    const local = LocalMinute();
    const minute = local % s64(60);
    const hour = ((local / s64(60)) % s64(12)) * s64(5) + minute / s64(10);
    Shape({session: session, props: {key: u64(14), start: center,
        end: RadialPoint(center, radius * 0.75, minute), thickness: 2.0,
        color: {r: u8(0), g: u8(0), b: u8(187), a: u8(255)}}});
    Shape({session: session, props: {key: u64(15), start: center,
        end: RadialPoint(center, radius / 2.0, hour), thickness: 2.0,
        color: {r: u8(0), g: u8(0), b: u8(85), a: u8(255)}}});
}

export function main(): s32 {
    GuestTime.LoadZone();
    return Surface.Run({title: "clock", width: s32(100), height: s32(100)},
        Draw, s32(1000));
}
