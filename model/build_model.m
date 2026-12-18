function build_model()
%BUILD_MODEL Builds model/dc_motor_speed_control.slx with the Simulink API.
%   Top level: speed reference with ramp, speed controller (1 kHz),
%   current controller (20 kHz) and the DC motor plant. Parameters are
%   variables (see motor_params.m and scenarios.m), so tests set them with
%   Simulink.SimulationInput and the model itself never changes.

mdl  = 'dc_motor_speed_control';
here = fileparts(mfilename('fullpath'));
if bdIsLoaded(mdl), close_system(mdl, 0); end
new_system(mdl);
set_param(mdl, 'SolverType', 'Fixed-step', 'Solver', 'ode4', 'FixedStep', 'Ts_i', ...
    'StopTime', 't_end', 'SolverMode', 'SingleTasking', ...
    'SaveOutput', 'on', 'OutputSaveName', 'yout', 'SaveFormat', 'Dataset', ...
    'ReturnWorkspaceOutputs', 'on');

%% top level: scenario sources
blk(mdl, 'built-in/Step', 'Speed reference', [40 40 70 70], ...
    'Time', 't_ref', 'Before', 'ref0', 'After', 'ref1', 'SampleTime', 'Ts_w');
blk(mdl, 'simulink/Discontinuities/Rate Limiter', 'Ramp', [120 40 150 70], ...
    'RisingSlewLimit', 'ramp_rate', 'FallingSlewLimit', '-ramp_rate', ...
    'SampleTimeMode', 'inherited', 'InitialCondition', '0');
blk(mdl, 'built-in/Step', 'Load torque', [40 260 70 290], ...
    'Time', 't_load', 'Before', '0', 'After', 'TL', 'SampleTime', 'Ts_i');
blk(mdl, 'built-in/Step', 'Supply voltage', [40 160 70 190], ...
    'Time', 't_vbus', 'Before', 'vbus0', 'After', 'vbus1', 'SampleTime', 'Ts_i');

%% speed controller
sc = subsys(mdl, 'Speed Controller', [220 30 340 110], {'ref_rpm', 'speed_rpm'}, {'i_ref'});
blk(sc, 'built-in/Sum', 'Error', [120 40 140 60], 'Inputs', '+-', 'IconShape', 'round');
blk(sc, 'simulink/Discrete/Discrete PID Controller', 'Speed PI', [200 30 260 70], ...
    'Controller', 'PI', 'P', 'Kp_w', 'I', 'Ki_w', 'SampleTime', 'Ts_w', ...
    'IntegratorMethod', 'Forward Euler', 'LimitOutput', 'on', ...
    'UpperSaturationLimit', 'I_max', 'LowerSaturationLimit', '-I_max', ...
    'AntiWindupMode', 'clamping');
wire(sc, 'ref_rpm/1', 'Error/1');
wire(sc, 'speed_rpm/1', 'Error/2');
wire(sc, 'Error/1', 'Speed PI/1');
wire(sc, 'Speed PI/1', 'i_ref/1');

%% current controller
cc = subsys(mdl, 'Current Controller', [420 30 540 130], {'i_ref', 'i_meas', 'vbus'}, {'v_bridge'});
blk(cc, 'built-in/Sum', 'Error', [120 40 140 60], 'Inputs', '+-', 'IconShape', 'round');
blk(cc, 'simulink/Discrete/Discrete PID Controller', 'Current PI', [200 30 260 70], ...
    'Controller', 'PI', 'P', 'Kp_i', 'I', 'Ki_i', 'SampleTime', 'Ts_i', ...
    'IntegratorMethod', 'Forward Euler', 'LimitOutput', 'on', ...
    'UpperSaturationLimit', 'V_nom', 'LowerSaturationLimit', '-V_nom', ...
    'AntiWindupMode', 'clamping');
blk(cc, 'simulink/Discontinuities/Saturation Dynamic', 'Supply limit', [320 30 380 90]);
blk(cc, 'built-in/Gain', 'Negate', [220 120 250 150], 'Gain', '-1');
wire(cc, 'i_ref/1', 'Error/1');
wire(cc, 'i_meas/1', 'Error/2');
wire(cc, 'Error/1', 'Current PI/1');
wire(cc, 'vbus/1', 'Supply limit/1');       % up
wire(cc, 'Current PI/1', 'Supply limit/2'); % u
wire(cc, 'vbus/1', 'Negate/1');
wire(cc, 'Negate/1', 'Supply limit/3');     % lo
wire(cc, 'Supply limit/1', 'v_bridge/1');

%% DC motor plant
%   L di/dt = v - R i - ke w
%   J dw/dt = ke i - B w - TL/gear
pm = subsys(mdl, 'DC Motor', [620 30 740 130], {'v_bridge', 'load_Nm'}, {'current_A', 'speed_rpm'});
place(pm, 'v_bridge', [20 43 50 57]);
place(pm, 'load_Nm', [20 283 50 297]);
place(pm, 'current_A', [760 73 790 87]);
place(pm, 'speed_rpm', [760 213 790 227]);
blk(pm, 'built-in/Sum', 'Voltage sum', [110 40 130 100], 'Inputs', '+--');
blk(pm, 'built-in/Gain', 'Inductance', [170 65 210 95], 'Gain', '1/L');
blk(pm, 'built-in/Integrator', 'Current', [250 65 280 95], 'InitialCondition', '0');
blk(pm, 'built-in/Gain', 'R', [170 125 210 155], 'Gain', 'R', 'Orientation', 'left');
blk(pm, 'built-in/Gain', 'Torque constant', [330 185 380 215], 'Gain', 'ke');
blk(pm, 'built-in/Gain', 'Gear', [110 275 160 305], 'Gain', '1/gear');
blk(pm, 'built-in/Sum', 'Torque sum', [420 180 440 300], 'Inputs', '+--');
blk(pm, 'built-in/Gain', 'Inertia', [480 205 520 235], 'Gain', '1/J');
blk(pm, 'built-in/Integrator', 'Speed', [560 205 590 235], 'InitialCondition', '0');
blk(pm, 'built-in/Gain', 'Friction', [480 260 520 290], 'Gain', 'B', 'Orientation', 'left');
blk(pm, 'built-in/Gain', 'Back-EMF', [330 345 380 375], 'Gain', 'ke', 'Orientation', 'left');
blk(pm, 'built-in/Gain', 'To rpm', [650 205 700 235], 'Gain', '60/(2*pi)/gear');
wire(pm, 'v_bridge/1', 'Voltage sum/1');
wire(pm, 'R/1', 'Voltage sum/2');
wire(pm, 'Back-EMF/1', 'Voltage sum/3');
wire(pm, 'Voltage sum/1', 'Inductance/1');
wire(pm, 'Inductance/1', 'Current/1');
wire(pm, 'Current/1', 'R/1');
wire(pm, 'Current/1', 'Torque constant/1');
wire(pm, 'Current/1', 'current_A/1');
wire(pm, 'Torque constant/1', 'Torque sum/1');
wire(pm, 'Friction/1', 'Torque sum/2');
wire(pm, 'load_Nm/1', 'Gear/1');
wire(pm, 'Gear/1', 'Torque sum/3');
wire(pm, 'Torque sum/1', 'Inertia/1');
wire(pm, 'Inertia/1', 'Speed/1');
wire(pm, 'Speed/1', 'Friction/1');
wire(pm, 'Speed/1', 'Back-EMF/1');
wire(pm, 'Speed/1', 'To rpm/1');
wire(pm, 'To rpm/1', 'speed_rpm/1');

%% top-level wiring and logged outputs (port order = order in yout)
blk(mdl, 'built-in/Outport', 'ref_rpm',   [820 30 850 44]);
blk(mdl, 'built-in/Outport', 'speed_rpm', [820 80 850 94]);
blk(mdl, 'built-in/Outport', 'current_A', [820 130 850 144]);
blk(mdl, 'built-in/Outport', 'voltage_V', [820 180 850 194]);
wire(mdl, 'Speed reference/1', 'Ramp/1');
wire(mdl, 'Ramp/1', 'Speed Controller/1', 'ref_rpm');
wire(mdl, 'Ramp/1', 'ref_rpm/1');
wire(mdl, 'Speed Controller/1', 'Current Controller/1', 'i_ref');
wire(mdl, 'Supply voltage/1', 'Current Controller/3', 'vbus');
wire(mdl, 'Current Controller/1', 'DC Motor/1', 'v_bridge');
wire(mdl, 'Current Controller/1', 'voltage_V/1');
wire(mdl, 'Load torque/1', 'DC Motor/2', 'load_Nm');
wire(mdl, 'DC Motor/1', 'Current Controller/2', 'current_A');
wire(mdl, 'DC Motor/1', 'current_A/1');
wire(mdl, 'DC Motor/2', 'Speed Controller/2', 'speed_rpm');
wire(mdl, 'DC Motor/2', 'speed_rpm/1');

for s = {sc, cc, mdl}   % DC Motor is laid out by hand
    try
        Simulink.BlockDiagram.arrangeSystem(s{1});
    catch
        % layout only, not needed for simulation
    end
end

save_system(mdl, fullfile(here, [mdl '.slx']));
fprintf('Built %s\n', fullfile(here, [mdl '.slx']));
end

function blk(sys, lib, name, pos, varargin)
add_block(lib, [sys '/' name], 'Position', pos, varargin{:});
end

function place(sys, name, pos)
set_param([sys '/' name], 'Position', pos);
end

function path = subsys(parent, name, pos, ins, outs)
path = [parent '/' name];
add_block('built-in/Subsystem', path, 'Position', pos);
for k = 1:numel(ins)
    add_block('built-in/Inport', [path '/' ins{k}], 'Position', [20 40+60*(k-1) 50 54+60*(k-1)]);
end
for k = 1:numel(outs)
    add_block('built-in/Outport', [path '/' outs{k}], 'Position', [700 40+60*(k-1) 730 54+60*(k-1)]);
end
end

function wire(sys, from, to, name)
h = add_line(sys, from, to, 'autorouting', 'on');
if nargin > 3
    set_param(h, 'Name', name);
end
end
