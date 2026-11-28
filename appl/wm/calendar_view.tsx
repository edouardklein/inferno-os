import * as Surface from "kryon/host/surface";
import * as State from "calendar_state";
import { Session } from "kryon/session";
import { Color } from "kryon/drawing_props";
import { TextAlign } from "kryon/text_align";
import { PointerSample } from "kryon/tree_input";
import { TreeRootBounds } from "kryon/tree";
import { Box } from "kryon/tsx/box";
import { Text } from "kryon/tsx/text";
import { TextField } from "kryon/tsx/text_field";

function Rect(session: Session, key: u64, x: s32, y: s32, width: s32, height: s32, color: Color): void {
    <Box session={session} props={{key: key, bounds: {x: float32(x), y: float32(y), width: float32(width), height: float32(height)}, fill: color}}/>;
}
function Label(session: Session, key: u64, x: s32, y: s32, width: s32, height: s32, label: string, size: s32, align: TextAlign, disabled: bool): void {
    <Text session={session} props={{key: key, bounds: {x: float32(x), y: float32(y), width: float32(width), height: float32(height)}, text: label, size: size, align: align, vertical_align: TextAlign.TextAlignCenter, disabled: disabled}}/>;
}
function Bevel(session: Session, key: u64, x: s32, y: s32, width: s32, height: s32, sunken: bool): void {
    const upper: Color = sunken ? State.dark : State.light;
    const lower: Color = sunken ? State.light : State.dark;
    Rect(session, key, x, y, width, s32(1), upper);
    Rect(session, key + u64(1), x, y, s32(1), height, upper);
    Rect(session, key + u64(2), x, y + height - s32(1), width, s32(1), lower);
    Rect(session, key + u64(3), x + width - s32(1), y, s32(1), height, lower);
}
function Outline(session: Session, key: u64, x: s32, y: s32, width: s32, height: s32, thick: s32, color: Color): void {
    Rect(session, key, x, y, width, thick, color);
    Rect(session, key + u64(1), x, y, thick, height, color);
    Rect(session, key + u64(2), x, y + height - thick, width, thick, color);
    Rect(session, key + u64(3), x + width - thick, y, thick, height, color);
}
function Control(session: Session, key: u64, id: s32, x: s32, y: s32, width: s32, height: s32, label: string, enabled: bool): void {
    const pointer = PointerSample(session);
    const hovered: bool = enabled && State.Inside(pointer.x, pointer.y, x, y, width, height);
    const sunken: bool = enabled && State.pressed_btn === id && hovered;
    Rect(session, key, x, y, width, height, hovered ? State.active : State.face);
    Bevel(session, key + u64(1), x, y, width, height, sunken);
    Label(session, key + u64(5), x, y, width, height, label, s32(12), TextAlign.TextAlignCenter, !enabled);
}
function Shape(session: Session, key: u64, x: s32, y: s32, width: s32, height: s32, shape: s32, fill: Color, outline: bool): void {
    if (shape === s32(State.Square)) {
        if (!outline) { Rect(session, key, x, y, width, height, fill); }
        Outline(session, key + u64(1), x, y, width, height, outline ? s32(2) : s32(1), State.black);
        return;
    }
    if (width / s32(2) < s32(1) || height / s32(2) < s32(1)) { return; }
    let next: u64 = key;
    const cx: s32 = x + width / s32(2);
    for (let row: s32 = s32(0); row < height; row = row + s32(1)) {
        const span = State.ShapeSpan(shape, row, width, height);
        if (span <= s32(0)) {
            Rect(session, next, cx, y + row, s32(1), s32(1), State.black);
            next = next + u64(1);
        } else if (outline) {
            Rect(session, next, cx - span, y + row, s32(2), s32(1), State.black);
            Rect(session, next + u64(1), cx + span - s32(1), y + row, s32(2), s32(1), State.black);
            next = next + u64(2);
        } else {
            Rect(session, next, cx - span, y + row, span * s32(2) + s32(1), s32(1), fill);
            Rect(session, next + u64(1), cx - span, y + row, s32(1), s32(1), State.black);
            Rect(session, next + u64(2), cx + span, y + row, s32(1), s32(1), State.black);
            next = next + u64(3);
        }
    }
}
function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    const bounds = TreeRootBounds(session);
    const l = State.Prepare(session, s32(bounds.width), s32(bounds.height));
    <Box session={session} props={{key: u64(1), bounds: bounds, fill: State.face}}/>;
    const clock = State.ClockLabel();
    Label(session, u64(2), s32(State.Pad), s32(State.Pad), l.set_x - s32(State.Pad) - s32(4), s32(20), TextView(clock), s32(12), TextAlign.TextAlignStart, false);
    Control(session, u64(10), s32(State.BtnSet), l.set_x, s32(State.Pad), s32(38), s32(20), "Set", State.modal_mode === s32(0));
    Control(session, u64(20), s32(State.BtnShow), l.show_x, s32(State.Pad), s32(46), s32(20), "Show", State.modal_mode === s32(0));
    Bevel(session, u64(30), s32(State.Pad), l.cal_top, l.win_w - s32(State.Pad) * s32(2), s32(State.CalHeadH) + s32(State.GridH) + s32(6), false);
    const monthLabel = State.DateLabel(l.year, l.month, s32(0));
    Label(session, u64(36), l.grid_x, l.cal_top + s32(2), l.bwd_m_x - l.grid_x - s32(6), s32(20), TextView(monthLabel), s32(13), TextAlign.TextAlignEnd, false);
    Control(session, u64(40), s32(State.BtnBwdMonth), l.bwd_m_x, l.cal_top + s32(2), s32(26), s32(20), "<<", State.modal_mode === s32(0));
    Control(session, u64(50), s32(State.BtnFwdMonth), l.fwd_m_x, l.cal_top + s32(2), s32(26), s32(20), ">>", State.modal_mode === s32(0));
    for (let wd: s32 = s32(0); wd < s32(7); wd = wd + s32(1)) {
        Label(session, u64(s32(60) + wd), l.grid_x + wd * s32(State.CellW), l.grid_y, s32(State.CellW), s32(State.CellH), State.DayName(wd), s32(12), TextAlign.TextAlignCenter, false);
    }
    for (let d: s32 = s32(1); d <= l.mdays; d = d + s32(1)) {
        const slot: s32 = l.first_wday + d - s32(1);
        const cx: s32 = l.grid_x + slot % s32(7) * s32(State.CellW);
        const cy: s32 = l.grid_y + (slot / s32(7) + s32(1)) * s32(State.CellH);
        const marker = State.DayMark(l.year, l.month, d);
        if (marker.kind > s32(0)) { Shape(session, u64(s32(1000) + d * s32(120)), cx + s32(2), cy + s32(1), s32(State.CellW) - s32(4), s32(State.CellH) - s32(2), marker.shape, marker.color, false); }
        if (State.sched_ready && d === l.day) { Outline(session, u64(s32(5000) + d * s32(8)), cx + s32(1), cy + s32(1), s32(State.CellW) - s32(2), s32(State.CellH) - s32(2), s32(3), State.black); }
        const label = State.DayLabel(d);
        Label(session, u64(s32(5500) + d), cx, cy, s32(State.CellW), s32(State.CellH), TextView(label), s32(12), TextAlign.TextAlignCenter, false);
    }
    if (State.sched_ready) { Schedule(session, l); }
    Modal(session, l);
}

function Schedule(session: Session, l: State.Layout): void {
    Bevel(session, u64(6000), s32(State.Pad), l.sched_top, l.win_w - s32(State.Pad) * s32(2), l.win_h - l.sched_top - s32(State.Pad), false);
    Control(session, u64(6010), s32(State.BtnDel), l.del_x, l.sched_top + s32(4), s32(32), s32(20), "Del", State.modal_mode === s32(0) && State.editor_text.count > s64(0));
    Control(session, u64(6020), s32(State.BtnSave), l.save_x, l.sched_top + s32(4), s32(40), s32(20), "Save", State.modal_mode === s32(0) && State.dirty);
    if (State.curr_mark > s32(0)) {
        const marker = State.MarkDetails(State.curr_mark);
        Shape(session, u64(6100), l.mark_col_x, l.sched_top + s32(5), s32(18), s32(18), s32(State.Square), marker.color, false);
        Shape(session, u64(6200), l.mark_shape_x, l.sched_top + s32(5), s32(18), s32(18), marker.shape, State.face, true);
    }
    const date = State.DateLabel(l.year, l.month, l.day);
    Label(session, u64(6030), l.bwd_d_x - s32(84), l.sched_top + s32(4), s32(80), s32(20), TextView(date), s32(12), TextAlign.TextAlignEnd, false);
    Control(session, u64(6040), s32(State.BtnBwdDay), l.bwd_d_x, l.sched_top + s32(4), s32(26), s32(20), "<<", State.modal_mode === s32(0));
    Control(session, u64(6050), s32(State.BtnFwdDay), l.fwd_d_x, l.sched_top + s32(4), s32(26), s32(20), ">>", State.modal_mode === s32(0));
    const tx: s32 = s32(State.Pad) + s32(4);
    const tw: s32 = l.win_w - s32(State.Pad) * s32(2) - s32(8);
    Rect(session, u64(6500), tx, l.text_top, tw, l.text_h, State.white);
    Bevel(session, u64(6501), tx, l.text_top, tw, l.text_h, true);
    const lineHeight: s32 = s32(16);
    let maxCols: s64 = s64((tw - s32(State.ScrollbarW) - s32(8)) / s32(7));
    if (maxCols < s64(12)) { maxCols = s64(12); }
    let lineIndex: s32 = s32(0);
    let pos: s64 = s64(0);
    let cursorLine: s32 = s32(0);
    let cursorCol: s64 = s64(0);
    let foundCursor: bool = false;
    while (true) {
        const start: s64 = pos;
        let end: s64 = pos;
        while (end < State.editor_text.count && State.editor_text[end] !== u8(10) && end - start < maxCols) { end = end + s64(1); }
        if (!foundCursor && State.editor_cursor >= start && State.editor_cursor <= end) {
            cursorLine = lineIndex; cursorCol = State.editor_cursor - start; foundCursor = true;
        }
        const ly: s32 = l.text_top + s32(4) + (lineIndex - State.editor_scroll) * lineHeight;
        if (ly >= l.text_top + s32(2) && ly + lineHeight <= l.text_top + l.text_h - s32(2) && end > start) {
            const line = State.EditorLine(start, end);
            <Text session={session} props={{key: u64(s32(6600) + lineIndex), bounds: {x: float32(tx + s32(6)), y: float32(ly), width: float32(tw - s32(State.ScrollbarW) - s32(8)), height: float32(lineHeight)}, text: TextView(line), size: s32(12)}}/>;
        }
        lineIndex = lineIndex + s32(1);
        if (end >= State.editor_text.count) { break; }
        if (State.editor_text[end] === u8(10)) { pos = end + s64(1); } else { pos = end; }
        if (pos === State.editor_text.count && State.editor_text[end] === u8(10)) {
            if (!foundCursor && State.editor_cursor === pos) { cursorLine = lineIndex; cursorCol = s64(0); foundCursor = true; }
            break;
        }
    }
    State.total_lines = lineIndex;
    const sbX: s32 = tx + tw - s32(State.ScrollbarW);
    const trackTop: s32 = l.text_top + s32(2);
    const trackHeight: s32 = l.text_h - s32(4);
    Rect(session, u64(6700), sbX, trackTop, s32(State.ScrollbarW), trackHeight, State.face);
    Bevel(session, u64(6701), sbX, trackTop, s32(State.ScrollbarW), trackHeight, true);
    let visible: s32 = (l.text_h - s32(8)) / lineHeight;
    if (visible < s32(1)) { visible = s32(1); }
    const most: s32 = State.total_lines - visible;
    if (most > s32(0)) {
        let thumbHeight: s32 = (trackHeight - s32(6)) * visible / State.total_lines;
        if (thumbHeight < s32(12)) { thumbHeight = s32(12); }
        if (State.editor_scroll > most) { State.editor_scroll = most; }
        const thumbY: s32 = trackTop + s32(3) + (trackHeight - s32(6) - thumbHeight) * State.editor_scroll / most;
        Rect(session, u64(6710), sbX + s32(2), thumbY, s32(State.ScrollbarW) - s32(4), thumbHeight, State.active);
        Bevel(session, u64(6711), sbX + s32(2), thumbY, s32(State.ScrollbarW) - s32(4), thumbHeight, false);
    }
    if (State.editor_focused && State.modal_mode === s32(0)) {
        const cy: s32 = l.text_top + s32(4) + (cursorLine - State.editor_scroll) * lineHeight;
        if (cy >= l.text_top + s32(2) && cy + lineHeight <= l.text_top + l.text_h - s32(2)) { Rect(session, u64(6990), tx + s32(6) + s32(cursorCol) * s32(7), cy, s32(1), lineHeight - s32(2), State.black); }
    }
}
function Modal(session: Session, l: State.Layout): void {
    const pointer = PointerSample(session);
    const mw: s32 = s32(250);
    const mx: s32 = (l.win_w - mw) / s32(2);
    if (State.modal_mode === s32(1)) {
        const mh: s32 = s32(126);
        const my: s32 = (l.win_h - mh) / s32(2);
        Rect(session, u64(7000), mx, my, mw, mh, State.face);
        Outline(session, u64(7001), mx, my, mw, mh, s32(2), State.black);
        <Text session={session} props={{key: u64(7010), bounds: {x: float32(mx + s32(8)), y: float32(my + s32(6)), width: float32(mw - s32(16)), height: 18.0}, text: "Set Time", size: s32(13)}}/>;
        Label(session, u64(7011), mx + s32(8), my + s32(30), s32(124), s32(24), "Date (YYYY/MM/DD):", s32(11), TextAlign.TextAlignStart, false);
        Label(session, u64(7012), mx + s32(8), my + s32(60), s32(124), s32(24), "Time (HH:MM.SS):", s32(11), TextAlign.TextAlignStart, false);
        const input = State.DialogInput(session, nativeSlice(State.typed_bytes));
        TextField({session: session, state: nativeRef(State.date_field), props: {key: u64(7020), focus_id: s32(7020), bounds: {x: float32(mx + s32(134)), y: float32(my + s32(28)), width: 106.0, height: 26.0}, max_bytes: s32(32), input: input}});
        TextField({session: session, state: nativeRef(State.time_field), props: {key: u64(7021), focus_id: s32(7021), bounds: {x: float32(mx + s32(134)), y: float32(my + s32(58)), width: 106.0, height: 26.0}, max_bytes: s32(32), input: input}});
        const okX: s32 = mx + mw - s32(122);
        const cancelX: s32 = mx + mw - s32(62);
        const by: s32 = my + mh - s32(28);
        Control(session, u64(7030), s32(State.BtnModalOk), okX, by, s32(52), s32(22), "Set", true);
        Control(session, u64(7040), s32(State.BtnModalCancel), cancelX, by, s32(54), s32(22), "Cancel", true);
        if (pointer.pressed) {
            if (State.Inside(pointer.x, pointer.y, okX, by, s32(52), s32(22))) { State.pressed_btn = s32(State.BtnModalOk); }
            else if (State.Inside(pointer.x, pointer.y, cancelX, by, s32(54), s32(22))) { State.pressed_btn = s32(State.BtnModalCancel); }
        }
        if (pointer.released) {
            if (State.pressed_btn === s32(State.BtnModalOk) && State.Inside(pointer.x, pointer.y, okX, by, s32(52), s32(22))) { State.ApplySetTime(); }
            else if (State.pressed_btn === s32(State.BtnModalCancel) && State.Inside(pointer.x, pointer.y, cancelX, by, s32(54), s32(22))) { State.CancelSetTime(); }
            State.pressed_btn = s32(State.BtnNone);
        }
    } else if (State.modal_mode === s32(2)) {
        const mh: s32 = s32(84);
        const my: s32 = (l.win_h - mh) / s32(2);
        Rect(session, u64(7100), mx, my, mw, mh, State.face);
        Outline(session, u64(7101), mx, my, mw, mh, s32(2), State.black);
        <Text session={session} props={{key: u64(7110), bounds: {x: float32(mx + s32(8)), y: float32(my + s32(10)), width: float32(mw - s32(16)), height: 36.0}, text: TextView(nativeSlice(State.notice_buf)), size: s32(12)}}/>;
        const okX: s32 = mx + (mw - s32(54)) / s32(2);
        const by: s32 = my + mh - s32(28);
        Control(session, u64(7120), s32(State.BtnModalOk), okX, by, s32(54), s32(22), "OK", true);
        if (pointer.pressed && State.Inside(pointer.x, pointer.y, okX, by, s32(54), s32(22))) { State.pressed_btn = s32(State.BtnModalOk); }
        if (pointer.released) {
            if (State.pressed_btn === s32(State.BtnModalOk) && State.Inside(pointer.x, pointer.y, okX, by, s32(54), s32(22))) { State.modal_mode = s32(0); }
            State.pressed_btn = s32(State.BtnNone);
        }
    }
}
export function main(): s32 { return State.Run(Draw); }
