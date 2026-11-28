import * as Surface from "kryon/host/surface";
import * as State from "view_state";
import * as NativeScroll from "kryon/scroll";
import { Session } from "kryon/session";
import { Rectangle } from "kryon/geometry";
import { TreeRootBounds } from "kryon/tree";
import { KeyboardTake } from "kryon/tree_input";
import { Box } from "kryon/tsx/box";
import { Button } from "kryon/tsx/button";
import { Text } from "kryon/tsx/text";
import { TextField } from "kryon/tsx/text_field";
import { Scroll } from "kryon/tsx/scroll";
import { Image } from "kryon/tsx/image";

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    State.Prepare(session);
    const bounds = TreeRootBounds(session);
    <Box session={session} props={{key: u64(1), bounds: bounds,
        fill: {r: u8(248), g: u8(250), b: u8(252), a: u8(255)}}}/>;
    const key = KeyboardTake(session);
    const edit = TextField({session: session, state: nativeRef(State.path_field),
        props: {key: u64(2), focus_id: s32(2),
            bounds: {x: bounds.x + 8.0, y: bounds.y + 8.0, width: bounds.width - 100.0, height: 32.0},
            placeholder: "Path to an image file", max_bytes: s32(1023),
            input: State.FieldInput(session, key)}});
    const open = Button({session: session, props: {key: u64(3),
        bounds: {x: bounds.x + bounds.width - 84.0, y: bounds.y + 8.0, width: 76.0, height: 32.0},
        label: "Open"}});
    if (open || edit.committed) { State.Load(session); }
    if (Button({session: session, props: {key: u64(13),
        bounds: {x: bounds.x + bounds.width - 84.0, y: bounds.y + 46.0, width: 76.0, height: 30.0},
        label: "Save"}})) { State.Save(); }
    const labels: [string, string, string, string] = ["Fit", "100%", "-", "+"];
    for (let index: s32 = s32(0); index < s32(4); index += s32(1)) {
        if (Button({session: session, props: {key: u64(s32(4) + index),
            bounds: {x: bounds.x + 8.0 + float32(index) * 68.0, y: bounds.y + 46.0,
                width: 62.0, height: 30.0}, label: labels[index]}})) {
            State.SetZoom(index);
        }
    }
    <Text session={session} props={{key: u64(8),
        bounds: {x: bounds.x + 8.0, y: bounds.y + bounds.height - 30.0,
            width: bounds.width - 16.0, height: 24.0}, text: State.Status(), size: s32(14)}}/>;
    const area: Rectangle = {x: bounds.x + 8.0, y: bounds.y + 84.0,
        width: bounds.width - 16.0, height: bounds.height - 120.0};
    if (area.width < 16.0 || area.height < 16.0) { return; }
    <Box session={session} props={{key: u64(9), bounds: area,
        fill: {r: u8(80), g: u8(86), b: u8(90), a: u8(255)}}}/>;
    if (!State.EnsureTexture(session)) { return; }
    const size = State.DisplayBounds(area);
    Scroll({session: session, props: {key: u64(10), bounds: area,
        content_height: s32(size.height) + s32(12), scroll_offset: State.scroll_y,
        immediate_wheel: true, manual_scroll: true},
        children: (vertical: NativeScroll.ScrollResult): void => {
            State.ScrollY(vertical.scroll_offset);
            Scroll({session: session, props: {key: u64(11),
                bounds: {x: vertical.viewport.x, y: vertical.viewport.y,
                    width: vertical.viewport.width - 12.0, height: vertical.viewport.height - 12.0},
                horizontal: true, content_width: s32(size.width), scroll_offset: State.scroll_x,
                immediate_wheel: true, manual_scroll: true},
                children: (horizontal: NativeScroll.ScrollResult): void => {
                    State.ScrollX(horizontal.scroll_offset);
                    let left = horizontal.content.x;
                    let top = vertical.content.y;
                    if (horizontal.viewport.width > size.width) {
                        left += (horizontal.viewport.width - size.width) / 2.0;
                    }
                    if (horizontal.viewport.height > size.height) {
                        top += (horizontal.viewport.height - size.height) / 2.0;
                    }
                    <Image session={session} props={{key: u64(12), texture: State.texture,
                        bounds: {x: left, y: top, width: size.width, height: size.height},
                        alt_text: "Opened image", tint: u32(4294967295n), smooth: true}}/>;
                }});
        }});
}

export function main(): s32 {
    const idle = State.Initialize();
    const result = Surface.RunRetained({title: "Image Viewer", width: s32(720), height: s32(520)},
        Draw, idle);
    State.Cleanup();
    return result;
}
