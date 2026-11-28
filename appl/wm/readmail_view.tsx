import * as Surface from "kryon/host/surface";
import * as State from "readmail_state";
import { Session } from "kryon/session";
import { TextAlign } from "kryon/text_align";
import { PointerSample } from "kryon/tree_input";
import { TreeRootBounds } from "kryon/tree";
import { Box } from "kryon/tsx/box";
import { Text } from "kryon/tsx/text";
import { Button } from "kryon/tsx/button";
import { TextField } from "kryon/tsx/text_field";
import { TextArea } from "kryon/tsx/text_area";

function Action(session: Session, key: s32, x: float32, y: float32, width: float32, label: string): void {
    if (Button({session: session, props: {key: u64(key),
        bounds: {x: x, y: y, width: width, height: 22.0}, label: label}})) { State.Command(key); }
}
function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    const bounds = TreeRootBounds(session);
    const w: float32 = bounds.width < 480.0 ? float32(State.WinW) : bounds.width;
    const h: float32 = bounds.height < 320.0 ? float32(State.WinH) : bounds.height;
    const input = State.Prepare(session, nativeSlice(State.typed_bytes));
    <Box session={session} props={{key: u64(1), bounds: {x: 0.0, y: 0.0, width: w, height: h}, fill: State.grey}}/>;
    Action(session, s32(10), 6.0, 4.0, 82.0, State.srv_fd >= s32(0) ? "Disconnect" : "Connect");
    Action(session, s32(11), 92.0, 4.0, 48.0, "Prev");
    Action(session, s32(12), 144.0, 4.0, 48.0, "Next");
    Action(session, s32(13), 196.0, 4.0, 56.0, "Delete");
    Action(session, s32(14), 256.0, 4.0, 54.0, "Reply");
    Action(session, s32(15), 314.0, 4.0, 68.0, "Forward");
    Action(session, s32(16), 386.0, 4.0, 68.0, "Headers");
    Action(session, s32(17), 458.0, 4.0, 52.0, "Save");
    <Text session={session} props={{key: u64(18), bounds: {x: 6.0, y: 28.0, width: w - 12.0, height: 18.0},
        text: TextView(nativeSlice(State.status_text)), size: s32(12)}}/>;
    let y: float32 = 48.0;
    if (State.show_connect) {
        <Box session={session} props={{key: u64(20), bounds: {x: 6.0, y: y, width: w - 12.0, height: 88.0}, fill: State.panel_bg}}/>;
        <Box session={session} props={{key: u64(21), bounds: {x: 6.0, y: y + 87.0, width: w - 12.0, height: 1.0}, fill: State.dark}}/>;
        <Text session={session} props={{key: u64(22), bounds: {x: 12.0, y: y + 6.0, width: 86.0, height: 22.0},
            text: "Mail Server:", size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
        const host = TextField({session: session, state: nativeRef(State.host_field), props: {key: u64(23), focus_id: s32(23),
            bounds: {x: 100.0, y: y + 6.0, width: w - 210.0, height: 22.0}, max_bytes: s32(250), input: input.field}});
        if (host.committed) { State.Command(s32(28)); }
        <Text session={session} props={{key: u64(24), bounds: {x: 12.0, y: y + 32.0, width: 86.0, height: 22.0},
            text: "User Name:", size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
        const user = TextField({session: session, state: nativeRef(State.user_field), props: {key: u64(25), focus_id: s32(25),
            bounds: {x: 100.0, y: y + 32.0, width: w - 210.0, height: 22.0}, max_bytes: s32(250), input: input.field}});
        if (user.committed) { State.Command(s32(28)); }
        <Text session={session} props={{key: u64(26), bounds: {x: 12.0, y: y + 58.0, width: 86.0, height: 22.0},
            text: "Secret:", size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
        const pass = TextField({session: session, state: nativeRef(State.pass_field), props: {key: u64(27), focus_id: s32(27),
            bounds: {x: 100.0, y: y + 58.0, width: w - 210.0, height: 22.0}, max_bytes: s32(250), input: input.field}});
        if (pass.committed) { State.Command(s32(28)); }
        Action(session, s32(28), w - 102.0, y + 6.0, 88.0, "Dial");
        Action(session, s32(29), w - 102.0, y + 32.0, 88.0, "Cancel");
        y = y + 92.0;
    }
    if (State.show_headers) {
        const listHeight: float32 = 116.0;
        const rowHeight: float32 = 18.0;
        <Box session={session} props={{key: u64(30), bounds: {x: 6.0, y: y, width: w - 12.0, height: listHeight}, fill: State.white}}/>;
        <Box session={session} props={{key: u64(31), bounds: {x: 6.0, y: y + listHeight - 1.0, width: w - 12.0, height: 1.0}, fill: State.dark}}/>;
        const pointer = PointerSample(session);
        for (let row: s32 = s32(0); row < s32(6); row = row + s32(1)) {
            const index: s64 = s64(State.hdr_scroll + row);
            if (index >= State.hdr_row_msgs.count) { break; }
            const rowY: float32 = y + 4.0 + float32(row) * rowHeight;
            const message = State.hdr_row_msgs[index];
            if (message === State.cmesg) {
                <Box session={session} props={{key: u64(s32(300) + row),
                    bounds: {x: 8.0, y: rowY, width: w - 16.0, height: rowHeight}, fill: State.sel_bg}}/>;
            }
            <Text session={session} props={{key: u64(s32(400) + row),
                bounds: {x: 10.0, y: rowY, width: w - 20.0, height: rowHeight},
                text: State.HeaderRow(index), size: s32(11), vertical_align: TextAlign.TextAlignCenter}}/>;
            if (pointer.pressed && pointer.x >= 8.0 && pointer.x <= w - 8.0 && pointer.y >= rowY && pointer.y < rowY + rowHeight) {
                State.SelectHeader(message);
            }
        }
        y = y + listHeight + 4.0;
    }
    {
        const hdr = TextArea({session: session, props: {key: u64(40), focus_id: s32(40),
            bounds: {x: 6.0, y: y, width: w - 12.0, height: 96.0},
            value: TextView(nativeSlice(State.hdr_text)), cursor: State.hdr_cursor, anchor: State.hdr_anchor,
            scroll_y: State.hdr_scroll_y, focused: State.hdr_focused, selecting: State.hdr_selecting,
            preferred_x: State.hdr_pref_x, preferred_x_valid: State.hdr_pref_x_valid,
            max_bytes: s32(State.MaxText), wrap: true, input: input.area}});
        State.CommitHeader(hdr);
    }
    y = y + 102.0;
    const body = TextArea({session: session, props: {key: u64(41), focus_id: s32(41),
        bounds: {x: 6.0, y: y, width: w - 12.0, height: h - y - 6.0},
        value: TextView(nativeSlice(State.body_text)), cursor: State.body_cursor, anchor: State.body_anchor,
        scroll_y: State.body_scroll_y, focused: State.body_focused, selecting: State.body_selecting,
        preferred_x: State.body_pref_x, preferred_x_valid: State.body_pref_x_valid,
        max_bytes: s32(State.MaxText), wrap: true, input: input.area}});
    State.CommitBody(body);
}
export function main(): s32 { return State.Run(Draw); }
