import * as Surface from "kryon/host/surface";
import * as State from "colors_state";
import * as Map from "color_map";
import { Session } from "kryon/session";
import { TreeRootBounds } from "kryon/tree";
import { Box } from "kryon/tsx/box";
import { Text } from "kryon/tsx/text";

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    const bounds = TreeRootBounds(session);
    const width = s32(bounds.width);
    const height = s32(bounds.height) - s32(24);
    State.Observe(session, width, height);
    if (width > s32(0) && height > s32(0)) {
        for (let row: s32 = s32(0); row < Map.Size; row += s32(1)) {
            const top = Map.CellEdge(row, height);
            const bottom = Map.CellEdge(row + s32(1), height);
            if (top === bottom) { continue; }
            for (let column: s32 = s32(0); column < Map.Size; column += s32(1)) {
                const left = Map.CellEdge(column, width);
                const right = Map.CellEdge(column + s32(1), width);
                if (left === right) { continue; }
                const index = row * Map.Size + column;
                const rgb = Map.At(index);
                <Box session={session} props={{key: u64(index + s32(2)),
                    bounds: {x: float32(left), y: float32(top + s32(24)),
                        width: float32(right - left), height: float32(bottom - top)},
                    fill: {r: u8(rgb.red), g: u8(rgb.green), b: u8(rgb.blue), a: u8(255)}}}/>;
            }
        }
    }
    <Text session={session} props={{key: u64(1),
        bounds: {x: 6.0, y: 0.0, width: bounds.width - 12.0, height: 24.0},
        text: State.Label(), size: s32(14)}}/>;
}

export function main(): s32 {
    return Surface.RunRetained({title: "Colors", width: s32(256), height: s32(280)}, Draw, s32(0));
}
