import * as Surface from "kryon/host/surface";
import * as State from "sam_state";
import { Session } from "kryon/session";
import { TextAlign } from "kryon/text_align";
import { PointerSample } from "kryon/tree_input";
import { TreeRootBounds } from "kryon/tree";
import { Box } from "kryon/tsx/box";
import { Text } from "kryon/tsx/text";
import { Button } from "kryon/tsx/button";
import { TextArea } from "kryon/tsx/text_area";

function EditAction(session: Session, key: u64, x: float32, y: float32, width: float32, height: float32, label: string, action: s32, popup: bool): void {
    if (Button({session: session, props: {key: key, bounds: {x: x, y: y, width: width, height: height}, label: label}})) {
        State.DoMenu2Action(action);
        if (popup) { State.popup_mode = s32(0); }
    }
}
function FileAction(session: Session, key: u64, x: float32, y: float32, width: float32, height: float32, label: string, action: s32, popup: bool): void {
    if (Button({session: session, props: {key: key, bounds: {x: x, y: y, width: width, height: height}, label: label}})) {
        State.DoMenu3Action(action);
        if (popup) { State.popup_mode = s32(0); }
    }
}
function Scrollbar(session: Session, key: u64, y: float32, height: float32, fid: s32): void {
    <Box session={session} props={{key: key, bounds: {x: 4.0, y: y, width: 14.0, height: height}, fill: State.track_bg}}/>;
    if (fid < s32(0) || height <= 4.0) { return; }
    const thumb = State.ScrollThumb(fid, y, height);
    <Box session={session} props={{key: key + u64(1), bounds: {x: 5.0, y: thumb.y, width: 12.0, height: thumb.height}, fill: State.thumb_bg}}/>;
    const pointer = PointerSample(session);
    if (pointer.pressed && pointer.x >= 4.0 && pointer.x <= 18.0 && pointer.y >= y && pointer.y <= y + height) {
        if (pointer.y < thumb.y) { State.ScrollCommand(fid, s32(State.ScrollPage), s32(-1)); }
        else if (pointer.y > thumb.y + thumb.height) { State.ScrollCommand(fid, s32(State.ScrollPage), s32(1)); }
        else { State.ScrollCommand(fid, s32(State.ScrollMoveTo), s32(((pointer.y - y) / height) * 1000.0)); }
    }
}
function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    const bounds = TreeRootBounds(session);
    const w: float32 = bounds.width < 420.0 ? float32(State.WinW) : bounds.width;
    const h: float32 = bounds.height < 300.0 ? float32(State.WinH) : bounds.height;
    const input = State.Prepare(session, w, h, nativeSlice(State.typed_bytes));
    if (State.Exited()) { return; }
    const pointer = PointerSample(session);
    <Box session={session} props={{key: u64(1), bounds: {x: 0.0, y: 0.0, width: w, height: h}, fill: State.grey}}/>;
    EditAction(session, u64(10), 4.0, 3.0, 44.0, 22.0, "Cut", s32(0), false);
    EditAction(session, u64(11), 52.0, 3.0, 50.0, 22.0, "Paste", s32(1), false);
    EditAction(session, u64(12), 106.0, 3.0, 50.0, 22.0, "Snarf", s32(2), false);
    EditAction(session, u64(13), 160.0, 3.0, 46.0, 22.0, "Look", s32(3), false);
    const sendLabel = State.SendLabel();
    EditAction(session, u64(14), 210.0, 3.0, 74.0, 22.0, TextView(sendLabel), s32(4), false);
    FileAction(session, u64(15), 294.0, 3.0, 46.0, 22.0, "New", s32(0), false);
    FileAction(session, u64(16), 344.0, 3.0, 54.0, 22.0, "Zerox", s32(1), false);
    FileAction(session, u64(17), 402.0, 3.0, 50.0, 22.0, "Close", s32(2), false);
    FileAction(session, u64(18), 456.0, 3.0, 50.0, 22.0, "Write", s32(3), false);
    if (State.Exited()) { return; }
    <Text session={session} props={{key: u64(19), bounds: {x: 512.0, y: 3.0, width: w - 518.0, height: 22.0}, text: State.ConnectionLabel(), size: s32(11), align: TextAlign.TextAlignEnd, vertical_align: TextAlign.TextAlignCenter}}/>;
    let tabX: float32 = 4.0;
    const maxTabs: s64 = State.MenuCount() > s64(12) ? s64(12) : State.MenuCount();
    for (let mi: s64 = s64(0); mi < maxTabs; mi = mi + s64(1)) {
        const label = State.MenuLabel(mi, true);
        const view = TextView(label);
        let width: float32 = float32(view.count * s64(7) + s64(16));
        if (width < 56.0) { width = 56.0; }
        if (width > 140.0) { width = 140.0; }
        if (tabX + width > w - 4.0) { break; }
        if (Button({session: session, props: {key: u64(s64(100) + mi), bounds: {x: tabX, y: 29.0, width: width, height: 22.0}, label: view}})) { State.SelectTab(mi); }
        tabX = tabX + width + 4.0;
    }
    const cmdY: float32 = 55.0;
    const cmdHeight: float32 = h < 360.0 ? 80.0 : 116.0;
    const workY: float32 = cmdY + 20.0 + cmdHeight + 6.0;
    const workHeight: float32 = h - workY - 24.0 < 80.0 ? 80.0 : h - workY - 24.0;
    const cid = State.CommandPane();
    const cmdTitle = State.Title(cid, "~~sam~~");
    <Box session={session} props={{key: u64(30), bounds: {x: 4.0, y: cmdY, width: w - 8.0, height: 20.0}, fill: State.cmd_focused ? State.active_bg : State.header_bg}}/>;
    <Text session={session} props={{key: u64(31), bounds: {x: 8.0, y: cmdY, width: w - 16.0, height: 20.0}, text: TextView(cmdTitle), size: s32(11), vertical_align: TextAlign.TextAlignCenter}}/>;
    Scrollbar(session, u64(32), cmdY + 20.0, cmdHeight, cid);
    State.CommandVisible(cid);
    {
        const visible = TextView(nativeSlice(State.cmd_vis_buf));
        const result = TextArea({session: session, props: {key: u64(35), focus_id: s32(35), bounds: {x: 20.0, y: cmdY + 20.0, width: w - 24.0, height: cmdHeight}, value: visible, cursor: State.cmd_cursor, anchor: State.cmd_anchor, scroll_y: State.cmd_scroll_y, focused: State.cmd_focused, selecting: State.cmd_selecting, preferred_x: State.cmd_pref_x, preferred_x_valid: State.cmd_pref_x_valid, max_bytes: s32(State.MaxDoc), wrap: true, input: input}});
        State.CommitCommand(cid, visible, result);
    }
    const wid = State.WorkPane(workHeight);
    const workTitle = State.Title(wid, "No work file");
    <Box session={session} props={{key: u64(40), bounds: {x: 4.0, y: workY, width: w - 8.0, height: 20.0}, fill: State.work_focused ? State.active_bg : State.header_bg}}/>;
    <Text session={session} props={{key: u64(41), bounds: {x: 8.0, y: workY, width: w * 0.55, height: 20.0}, text: TextView(workTitle), size: s32(11), vertical_align: TextAlign.TextAlignCenter}}/>;
    <Text session={session} props={{key: u64(42), bounds: {x: w * 0.55 + 8.0, y: workY, width: w * 0.45 - 16.0, height: 20.0}, text: TextView(nativeSlice(State.status_text)), size: s32(11), align: TextAlign.TextAlignEnd, vertical_align: TextAlign.TextAlignCenter}}/>;
    Scrollbar(session, u64(43), workY + 20.0, workHeight, wid);
    State.WorkVisible(wid);
    {
        const visible = TextView(nativeSlice(State.work_vis_buf));
        const result = TextArea({session: session, props: {key: u64(46), focus_id: s32(46), bounds: {x: 20.0, y: workY + 20.0, width: w - 24.0, height: workHeight}, value: visible, cursor: State.work_cursor, anchor: State.work_anchor, scroll_y: State.work_scroll_y, focused: State.work_focused, selecting: State.work_selecting, preferred_x: State.work_pref_x, preferred_x_valid: State.work_pref_x_valid, max_bytes: s32(State.MaxDoc), wrap: true, input: input}});
        State.CommitWork(wid, visible, result);
    }
    State.Click(pointer);
    if (State.popup_mode === s32(2)) {
        const pw: float32 = 104.0;
        const ph: float32 = 114.0;
        <Box session={session} props={{key: u64(200), bounds: {x: State.popup_x, y: State.popup_y, width: pw, height: ph}, fill: State.menu_bg}}/>;
        <Box session={session} props={{key: u64(201), bounds: {x: State.popup_x, y: State.popup_y + ph - 1.0, width: pw, height: 1.0}, fill: State.dark}}/>;
        EditAction(session, u64(202), State.popup_x + 2.0, State.popup_y + 2.0, pw - 4.0, 20.0, "cut", s32(0), true);
        EditAction(session, u64(203), State.popup_x + 2.0, State.popup_y + 24.0, pw - 4.0, 20.0, "paste", s32(1), true);
        EditAction(session, u64(204), State.popup_x + 2.0, State.popup_y + 46.0, pw - 4.0, 20.0, "snarf", s32(2), true);
        EditAction(session, u64(205), State.popup_x + 2.0, State.popup_y + 68.0, pw - 4.0, 20.0, "look", s32(3), true);
        EditAction(session, u64(206), State.popup_x + 2.0, State.popup_y + 90.0, pw - 4.0, 20.0, TextView(sendLabel), s32(4), true);
        if (pointer.pressed && (pointer.x < State.popup_x || pointer.x > State.popup_x + pw || pointer.y < State.popup_y || pointer.y > State.popup_y + ph)) { State.popup_mode = s32(0); }
    }
    if (State.popup_mode === s32(3)) {
        const nfiles: s64 = State.MenuCount() > s64(8) ? s64(8) : State.MenuCount();
        const pw: float32 = 144.0;
        const ph: float32 = float32(s64(92) + nfiles * s64(22));
        if (State.popup_y + ph > h) { State.popup_y = h - ph; if (State.popup_y < 0.0) { State.popup_y = 0.0; } }
        <Box session={session} props={{key: u64(220), bounds: {x: State.popup_x, y: State.popup_y, width: pw, height: ph}, fill: State.menu_bg}}/>;
        <Box session={session} props={{key: u64(221), bounds: {x: State.popup_x, y: State.popup_y + ph - 1.0, width: pw, height: 1.0}, fill: State.dark}}/>;
        FileAction(session, u64(222), State.popup_x + 2.0, State.popup_y + 2.0, pw - 4.0, 20.0, "new", s32(0), true);
        FileAction(session, u64(223), State.popup_x + 2.0, State.popup_y + 24.0, pw - 4.0, 20.0, "zerox", s32(1), true);
        FileAction(session, u64(224), State.popup_x + 2.0, State.popup_y + 46.0, pw - 4.0, 20.0, "close", s32(2), true);
        FileAction(session, u64(225), State.popup_x + 2.0, State.popup_y + 68.0, pw - 4.0, 20.0, "write", s32(3), true);
        if (State.Exited()) { return; }
        for (let mi: s64 = s64(0); mi < nfiles; mi = mi + s64(1)) {
            const label = State.MenuLabel(mi, false);
            if (Button({session: session, props: {key: u64(s64(230) + mi), bounds: {x: State.popup_x + 2.0, y: State.popup_y + 90.0 + float32(mi * s64(22)), width: pw - 4.0, height: 20.0}, label: TextView(label)}})) { State.SelectMenu(mi); }
        }
        if (pointer.pressed && (pointer.x < State.popup_x || pointer.x > State.popup_x + pw || pointer.y < State.popup_y || pointer.y > State.popup_y + ph)) { State.popup_mode = s32(0); }
    }
}
export function main(): s32 { return State.Run(Draw); }
