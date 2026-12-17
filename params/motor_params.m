function p = motor_params()
%MOTOR_PARAMS Motor, controller and solver parameters.
%   Same 12 V 30:1 gearmotor and controller design as my STM32 motor
%   control project (stm32-dc-motor-control). Motor values are typical
%   datasheet values, not measured.

% DC motor (values at the motor shaft)
p.R    = 2.18;      % winding resistance, ohm (5.5 A stall current at 12 V)
p.L    = 1.0e-3;    % winding inductance, H
p.ke   = 0.011;     % back-EMF and torque constant, V s/rad = N m/A
p.J    = 3.1e-6;    % inertia incl. reflected load, kg m^2
p.B    = 2.1e-6;    % viscous friction, N m s/rad
p.gear = 30;        % gear ratio, speeds and load torque are at the output shaft

% Sample times
p.Ts_i = 50e-6;     % current loop, 20 kHz (also the solver step)
p.Ts_w = 1e-3;      % speed loop, 1 kHz

% Speed controller: output is the current reference
p.Kp_w  = 0.06;     % A/rpm
p.Ki_w  = 0.6;      % A/(rpm s), PI zero at 10 rad/s
p.I_max = 3.0;      % current limit, A

% Current controller: output is the bridge voltage
p.Kp_i  = 6.3;              % V/A
p.Ki_i  = p.Kp_i*p.R/p.L;   % PI zero cancels the electrical pole R/L
p.V_nom = 12;               % internal limit of the PI, V
end
