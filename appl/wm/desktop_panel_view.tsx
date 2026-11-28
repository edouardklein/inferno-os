import * as State from "desktop_panel_state";
import * as Panel from "taijios_panel";
import * as Theme from "kryon/theme";
import { Rectangle } from "kryon/geometry";

interface RectProps { bounds: Rectangle; fill: u32; label: string; }
function Rect(props: RectProps): void {
    Panel.Paint(s32(props.bounds.x), s32(props.bounds.y), s32(props.bounds.width),
        s32(props.bounds.height), s32(props.fill), props.label);
}
interface ButtonProps { bounds: Rectangle; label: string; selected: bool; cascade: bool; palette: Theme.Palette; }
function Button(props: ButtonProps): void {
    const bounds = props.bounds;
    let fill = props.palette.surface;
    let ink = props.palette.foreground;
    if (props.selected) {
        fill = Theme.StateLayer(props.palette.surface, props.palette.accent, u32(18));
        ink = props.palette.selection_text;
    }
    <Rect bounds={bounds} fill={fill} label=""/>;
    let reserved: float32 = 18.0;
    if (props.cascade) { reserved = reserved + 10.0; }
    <Rect bounds={{x: bounds.x + 9.0, y: bounds.y, width: bounds.width - reserved, height: bounds.height}}
        fill={ink} label={props.label}/>;
    if (props.cascade) {
        <Rect bounds={{x: bounds.x + bounds.width - 17.0, y: bounds.y, width: 9.0, height: bounds.height}}
            fill={ink} label=">"/>;
    }
}
interface MenuRowProps { row: State.PanelRowView; bounds: Rectangle; selected: bool; palette: Theme.Palette; }
function MenuRow(props: MenuRowProps): void {
    if (props.row.separator) {
        <Rect bounds={{x: props.bounds.x + 8.0, y: props.bounds.y + 11.0,
            width: props.bounds.width - 16.0, height: 1.0}} fill={props.palette.border} label=""/>;
    } else {
        <Button bounds={props.bounds} label={props.row.label} selected={props.selected}
            cascade={props.row.cascade} palette={props.palette}/>;
    }
}
function Paint(width: s32, height: s32): void {
    const state = State.PanelViewSnapshot();
    const palette = Theme.LightPalette();
    <Rect bounds={{x: 0.0, y: 0.0, width: float32(width), height: float32(height)}} fill={palette.surface_muted} label=""/>;
    const dockTop = height - State.DockHeight;
    <Button bounds={{x: 4.0, y: float32(dockTop + s32(3)), width: 74.0, height: 26.0}}
        label="Start" selected={state.opened} cascade={false} palette={palette}/>;
    for (let i = s32(0); i < state.task_count; i = i + s32(1)) {
        const row = State.PanelTaskRow(i);
        <Button bounds={State.TaskBounds(i, width, dockTop)} label={row.label}
            selected={state.pressed_task === row.id} cascade={false} palette={palette}/>;
    }
    if (!state.opened || dockTop <= s32(0)) { return; }
    const column = State.ColumnWidth(width);
    let menuWidth: s32 = s32(State.MenuWidth + State.SubmenuWidth);
    if (menuWidth > width) { menuWidth = width; }
    for (let i = state.first_primary; i < state.primary_count; i = i + s32(1)) {
        const bounds = State.RowBounds(i - state.first_primary, s32(0), column);
        if (bounds.y >= float32(dockTop)) { break; }
        const row = State.PanelPrimaryRow(i);
        <MenuRow row={row} bounds={bounds} selected={row.index === state.category ||
            (state.keyboard_column === s32(0) && state.selected_row === i)} palette={palette}/>;
    }
    for (let i = state.first_secondary; i < state.secondary_count; i = i + s32(1)) {
        const bounds = State.RowBounds(i - state.first_secondary, column, menuWidth - column);
        if (bounds.y >= float32(dockTop)) { break; }
        <MenuRow row={State.PanelSecondaryRow(i)} bounds={bounds}
            selected={state.keyboard_column === s32(1) && state.selected_row === i} palette={palette}/>;
    }
}
export function main(): s32 { return State.Run(Paint); }
