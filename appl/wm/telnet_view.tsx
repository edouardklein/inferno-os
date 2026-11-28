import * as Surface from "kryon/host/surface";
import * as State from "telnet_state";
import { Session } from "kryon/session";
import { TextAlign } from "kryon/text_align";
import { PointerSample } from "kryon/tree_input";
import { TreeRootBounds } from "kryon/tree";
import { Box } from "kryon/tsx/box";
import { Text } from "kryon/tsx/text";
import { Button } from "kryon/tsx/button";
import { TextField } from "kryon/tsx/text_field";
import { TextArea } from "kryon/tsx/text_area";

function Action(session: Session, key: s32, x: float32, y: float32, width: float32, height: float32, label: string): void {
    if (Button({session: session, props: {key: u64(key),
        bounds: {x: x, y: y, width: width, height: height}, label: label}})) { State.Command(key); }
}
function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    const bounds = TreeRootBounds(session);
    const w: float32 = bounds.width < 440.0 ? float32(State.WinW) : bounds.width;
    const h: float32 = bounds.height < 280.0 ? float32(State.WinH) : bounds.height;
    const input = State.Prepare(session, w, h, nativeSlice(State.typed_bytes));
    const pointer = PointerSample(session);
    <Box session={session} props={{key: u64(1), bounds: {x: 0.0, y: 0.0, width: w, height: h}, fill: State.grey}}/>;
    Action(session, s32(10), 6.0, 4.0, 82.0, 22.0, State.net_fd >= s32(0) ? "Disconnect" : "Connect");
    Action(session, s32(11), 92.0, 4.0, 56.0, 22.0, State.LineMode() ? "Line*" : "Line");
    Action(session, s32(12), 152.0, 4.0, 68.0, 22.0, State.sess.mcrlf ? "CR->LF*" : "CR->LF");
    Action(session, s32(13), 224.0, 4.0, 56.0, 22.0, State.holding ? "Hold*" : "Hold");
    Action(session, s32(14), 286.0, 4.0, 46.0, 22.0, "Cut");
    Action(session, s32(15), 336.0, 4.0, 54.0, 22.0, "Paste");
    Action(session, s32(16), 394.0, 4.0, 54.0, 22.0, "Snarf");
    Action(session, s32(17), 452.0, 4.0, 52.0, 22.0, "Send");
    if (Button({session: session, props: {key: u64(18), bounds: {x: w - 56.0, y: 4.0, width: 50.0, height: 22.0}, label: "Exit"}})) {
        State.Exit(); return;
    }
    <Text session={session} props={{key: u64(19), bounds: {x: 6.0, y: 28.0, width: w - 12.0, height: 18.0},
        text: TextView(nativeSlice(State.status_text)), size: s32(12)}}/>;
    let y: float32 = 48.0;
    if (State.show_connect) {
        <Box session={session} props={{key: u64(20), bounds: {x: 6.0, y: y, width: w - 12.0, height: 62.0}, fill: State.panel_bg}}/>;
        <Box session={session} props={{key: u64(21), bounds: {x: 6.0, y: y + 61.0, width: w - 12.0, height: 1.0}, fill: State.dark}}/>;
        <Text session={session} props={{key: u64(22), bounds: {x: 12.0, y: y + 6.0, width: 52.0, height: 22.0},
            text: "Host:", size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
        const host = TextField({session: session, state: nativeRef(State.host_field), props: {key: u64(23), focus_id: s32(23),
            bounds: {x: 68.0, y: y + 6.0, width: w - 178.0, height: 22.0}, max_bytes: s32(250), input: input.field}});
        if (host.committed) { State.Command(s32(26)); }
        <Text session={session} props={{key: u64(24), bounds: {x: 12.0, y: y + 32.0, width: 52.0, height: 22.0},
            text: "Port:", size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
        const port = TextField({session: session, state: nativeRef(State.port_field), props: {key: u64(25), focus_id: s32(25),
            bounds: {x: 68.0, y: y + 32.0, width: w - 178.0, height: 22.0}, max_bytes: s32(60), input: input.field}});
        if (port.committed) { State.Command(s32(26)); }
        Action(session, s32(26), w - 102.0, y + 6.0, 88.0, 22.0, "Dial");
        Action(session, s32(27), w - 102.0, y + 32.0, 88.0, 22.0, "Cancel");
        y = y + 66.0;
    }
    {
        const result = TextArea({session: session, props: {key: u64(40), focus_id: s32(40),
            bounds: {x: 6.0, y: y, width: w - 12.0, height: h - y - 6.0},
            value: TextView(nativeSlice(State.transcript)), cursor: State.ta_cursor, anchor: State.ta_anchor,
            scroll_y: State.ta_scroll_y, focused: State.ta_focused, selecting: State.ta_selecting,
            preferred_x: State.ta_pref_x, preferred_x_valid: State.ta_pref_x_valid,
            max_bytes: s32(State.MaxTranscript), wrap: true, input: input.area}});
        State.CommitArea(result);
    }
    if (State.show_popup) {
        <Box session={session} props={{key: u64(50),
            bounds: {x: State.popup_x, y: State.popup_y, width: 78.0, height: 92.0}, fill: State.menu_bg}}/>;
        Action(session, s32(51), State.popup_x + 2.0, State.popup_y + 2.0, 74.0, 20.0, "Cut");
        Action(session, s32(52), State.popup_x + 2.0, State.popup_y + 24.0, 74.0, 20.0, "Paste");
        Action(session, s32(53), State.popup_x + 2.0, State.popup_y + 46.0, 74.0, 20.0, "Snarf");
        Action(session, s32(54), State.popup_x + 2.0, State.popup_y + 68.0, 74.0, 20.0, "Send");
        if (pointer.pressed && (pointer.x < State.popup_x || pointer.x > State.popup_x + 78.0 || pointer.y < State.popup_y || pointer.y > State.popup_y + 92.0)) {
            State.show_popup = false;
        }
    }
}
export function main(): s32 { return State.Run(Draw); }
