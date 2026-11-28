import * as Surface from "kryon/host/surface";
import * as State from "brutus_state";
import * as NativeArea from "kryon/text_area";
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
    if (Button({session: session, props: {key: u64(key), bounds: {x: x, y: y, width: width, height: height}, label: label}})) { State.Command(key); }
}
function Label(session: Session, key: u64, x: float32, y: float32, width: float32, label: string): void {
    <Text session={session} props={{key: key, bounds: {x: x, y: y, width: width, height: 22.0}, text: label, size: s32(11), vertical_align: TextAlign.TextAlignCenter}}/>;
}
function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    const bounds = TreeRootBounds(session);
    const w: float32 = bounds.width < 580.0 ? float32(State.WinW) : bounds.width;
    const h: float32 = bounds.height < 360.0 ? float32(State.WinH) : bounds.height;
    const input = State.Prepare(session, w, h, nativeSlice(State.typed_bytes));
    const pointer = PointerSample(session);
    <Box session={session} props={{key: u64(1), bounds: {x: 0.0, y: 0.0, width: w, height: h}, fill: State.grey}}/>;
    Action(session, s32(10), 4.0, 3.0, 44.0, 22.0, "New");
    Action(session, s32(11), 52.0, 3.0, 56.0, 22.0, "Open...");
    Action(session, s32(12), 112.0, 3.0, 58.0, 22.0, "Write...");
    Action(session, s32(13), 174.0, 3.0, 46.0, 22.0, State.dirty ? "Put*" : "Put");
    Action(session, s32(14), 224.0, 3.0, 74.0, 22.0, State.fonts_ok ? "SGML:ON" : "SGML:OFF");
    Action(session, s32(15), 302.0, 3.0, 76.0, 22.0, State.hebrew_mode ? "Hebrew:ON" : "Hebrew");
    Action(session, s32(16), 382.0, 3.0, 44.0, 22.0, "Ext");
    Action(session, s32(17), 430.0, 3.0, 44.0, 22.0, "Tag");
    Action(session, s32(18), 478.0, 3.0, 46.0, 22.0, "Look");
    Label(session, u64(19), 528.0, 3.0, 34.0, "Cmd:");
    const cmd = TextField({session: session, state: nativeRef(State.cmd_field), props: {key: u64(20), focus_id: s32(20), bounds: {x: 562.0, y: 3.0, width: w - 568.0, height: 22.0}, max_bytes: s32(250), input: input.field}});
    if (cmd.committed) { State.Command(s32(20)); }
    Action(session, s32(21), 4.0, 29.0, 46.0, 22.0, "Font");
    Action(session, s32(22), 54.0, 29.0, 44.0, 22.0, "Size");
    Action(session, s32(23), 102.0, 29.0, 42.0, 22.0, "F&S");
    Action(session, s32(24), 148.0, 29.0, 68.0, 22.0, State.apply_font ? "[x]Apply" : "[ ]Apply");
    Action(session, s32(25), 220.0, 29.0, 60.0, 22.0, State.FontLabel());
    const sizeLabel = State.SizeLabel();
    Action(session, s32(26), 284.0, 29.0, 48.0, 22.0, TextView(sizeLabel));
    Label(session, u64(27), 338.0, 29.0, w - 344.0, TextView(nativeSlice(State.status_text)));
    let y: float32 = 55.0;
    if (State.panel_mode === s32(1)) {
        <Box session={session} props={{key: u64(60), bounds: {x: 4.0, y: y, width: w - 8.0, height: 82.0}, fill: State.panel_bg}}/>;
        <Box session={session} props={{key: u64(61), bounds: {x: 4.0, y: y + 81.0, width: w - 8.0, height: 1.0}, fill: State.dark}}/>;
        for (let b: s32 = s32(0); b < State.TagCount(); b = b + s32(1)) {
            const label = State.TagLabel(b);
            Action(session, s32(100) + b, 8.0 + float32(b % s32(5)) * 118.0, y + 4.0 + float32(b / s32(5)) * 25.0, 114.0, 22.0, TextView(label));
        }
        Action(session, s32(120), w - 144.0, y + 54.0, 64.0, 22.0, "Apply");
        Action(session, s32(121), w - 74.0, y + 54.0, 64.0, 22.0, "Cancel");
        y = y + 86.0;
    }
    if (State.panel_mode === s32(2)) {
        <Box session={session} props={{key: u64(62), bounds: {x: 4.0, y: y, width: w - 8.0, height: 56.0}, fill: State.panel_bg}}/>;
        <Box session={session} props={{key: u64(63), bounds: {x: 4.0, y: y + 55.0, width: w - 8.0, height: 1.0}, fill: State.dark}}/>;
        for (let k: s32 = s32(0); k < s32(4); k = k + s32(1)) {
            const label = State.ExtensionLabel(k);
            Action(session, s32(130) + k, 8.0 + float32(k) * 76.0, y + 4.0, 72.0, 22.0, TextView(label));
        }
        Label(session, u64(135), 8.0, y + 30.0, 44.0, "Args:");
        const ext = TextField({session: session, state: nativeRef(State.ext_arg_field), props: {key: u64(136), focus_id: s32(136), bounds: {x: 54.0, y: y + 30.0, width: w - 208.0, height: 22.0}, max_bytes: s32(250), input: input.field}});
        if (ext.committed) { State.Command(s32(137)); }
        Action(session, s32(137), w - 148.0, y + 30.0, 68.0, 22.0, "Insert");
        Action(session, s32(138), w - 74.0, y + 30.0, 64.0, 22.0, "Cancel");
        y = y + 60.0;
    }
    if (State.panel_mode === s32(3)) {
        <Box session={session} props={{key: u64(64), bounds: {x: 4.0, y: y, width: w - 8.0, height: 56.0}, fill: State.panel_bg}}/>;
        <Box session={session} props={{key: u64(65), bounds: {x: 4.0, y: y + 55.0, width: w - 8.0, height: 1.0}, fill: State.dark}}/>;
        Label(session, u64(140), 8.0, y + 4.0, 44.0, "File:");
        const file = TextField({session: session, state: nativeRef(State.write_name_field), props: {key: u64(141), focus_id: s32(141), bounds: {x: 54.0, y: y + 4.0, width: w - 208.0, height: 22.0}, max_bytes: s32(250), input: input.field}});
        if (file.committed) { State.Command(s32(145)); }
        Action(session, s32(142), w - 148.0, y + 4.0, 68.0, 22.0, "Browse");
        Action(session, s32(143), w - 74.0, y + 4.0, 64.0, 22.0, "Cancel");
        Action(session, s32(144), 54.0, y + 30.0, 124.0, 22.0, State.write_sgml ? "[x] Write SGML" : "[ ] Write SGML");
        Action(session, s32(145), 184.0, y + 30.0, 68.0, 22.0, "OK");
        y = y + 60.0;
    }
    if (State.panel_mode === s32(4)) {
        <Box session={session} props={{key: u64(66), bounds: {x: 4.0, y: y, width: w - 8.0, height: 32.0}, fill: State.panel_bg}}/>;
        Label(session, u64(150), 8.0, y + 5.0, 190.0, "Warning: document is dirty.");
        Action(session, s32(151), 204.0, y + 5.0, 130.0, 22.0, "Write & Proceed");
        Action(session, s32(152), 340.0, y + 5.0, 76.0, 22.0, "Proceed");
        Action(session, s32(153), 422.0, y + 5.0, 68.0, 22.0, "Cancel");
        y = y + 36.0;
    }
    {
        const spans: NativeSlice<NativeArea.ColorSpan> = nativeSlice(State.ta_spans);
        const result = TextArea({session: session, props: {key: u64(40), focus_id: s32(40), bounds: {x: 4.0, y: y, width: w - 8.0, height: h - y - 4.0}, value: TextView(nativeSlice(State.doc_text)), colors: spans, cursor: State.ta_cursor, anchor: State.ta_anchor, scroll_y: State.ta_scroll_y, focused: State.ta_focused, selecting: State.ta_selecting, preferred_x: State.ta_pref_x, preferred_x_valid: State.ta_pref_x_valid, max_bytes: s32(State.MaxDoc), wrap: true, input: input.area}});
        State.CommitArea(result);
    }
    State.FinishArea();
    if (State.show_popup) {
        <Box session={session} props={{key: u64(50), bounds: {x: State.popup_x, y: State.popup_y, width: 78.0, height: 92.0}, fill: State.menu_bg}}/>;
        Action(session, s32(51), State.popup_x + 2.0, State.popup_y + 2.0, 74.0, 20.0, "Cut");
        Action(session, s32(52), State.popup_x + 2.0, State.popup_y + 24.0, 74.0, 20.0, "Paste");
        Action(session, s32(53), State.popup_x + 2.0, State.popup_y + 46.0, 74.0, 20.0, "Snarf");
        Action(session, s32(54), State.popup_x + 2.0, State.popup_y + 68.0, 74.0, 20.0, "Look");
        if (pointer.pressed && (pointer.x < State.popup_x || pointer.x > State.popup_x + 78.0 || pointer.y < State.popup_y || pointer.y > State.popup_y + 92.0)) { State.show_popup = false; }
    }
}
export function main(): s32 { return State.Run(Draw); }
