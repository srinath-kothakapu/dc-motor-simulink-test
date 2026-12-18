function plot_results()
%PLOT_RESULTS Simulink results with the Python reference on top (docs/*.png).
root = project_root();
model = 'dc_motor_speed_control';
load_system(model);
if ~isfolder(fullfile(root, 'docs')), mkdir(fullfile(root, 'docs')); end
f = figure('Visible', 'off', 'Position', [0 0 1100 700]);
tl = tiledlayout(f, 2, 2, 'TileSpacing', 'compact');
plots = {'step_200', 'speed_rpm', 'Speed step 0 \rightarrow 200 rpm'; ...
         'hard_start_300', 'current_A', 'Hard start to 300 rpm: current'; ...
         'load_step', 'speed_rpm', '0.5 N m load step at 1 s'; ...
         'reverse', 'speed_rpm', 'Reversal +200 \rightarrow -200 rpm'};
for k = 1:size(plots, 1)
    s = run_scenario(plots{k, 1}, model);
    ref = readmatrix(fullfile(root, 'reference', [plots{k, 1} '.csv']), 'NumHeaderLines', 1);
    ax = nexttile(tl);
    if strcmp(plots{k, 2}, 'speed_rpm')
        plot(ax, s.t, s.w, 'LineWidth', 1.5); hold(ax, 'on');
        plot(ax, ref(:, 1), ref(:, 4), '--', 'LineWidth', 1.2);
        stairs(ax, s.tr, s.ref, ':', 'LineWidth', 1.2, 'Color', [0.4 0.4 0.4]);
        ylabel(ax, 'speed (rpm)');
        loc = 'southeast';
        if strcmp(plots{k, 1}, 'reverse'), loc = 'northeast'; end
        legend(ax, 'Simulink', 'Python reference', 'ramped reference', 'Location', loc);
    else
        plot(ax, s.t, s.i, 'LineWidth', 1.5); hold(ax, 'on');
        plot(ax, ref(:, 1), ref(:, 5), '--', 'LineWidth', 1.2);
        yline(ax, 3, 'r:', '3 A limit');
        ylabel(ax, 'current (A)');
        legend(ax, 'Simulink', 'Python reference', 'Location', 'east');
        ylim(ax, [0 3.5]);
    end
    title(ax, plots{k, 3}); xlabel(ax, 'time (s)'); grid(ax, 'on');
end
exportgraphics(f, fullfile(root, 'docs', 'results.png'), 'Resolution', 110);
close(f);

try   % picture of the model for the README
    open_system(model);
    print(['-s' model], '-dpng', '-r110', fullfile(root, 'docs', 'model_top.png'));
    print(['-s' model '/DC Motor'], '-dpng', '-r110', fullfile(root, 'docs', 'model_motor.png'));
    print(['-s' model '/Current Controller'], '-dpng', '-r110', fullfile(root, 'docs', 'model_current.png'));
catch e
    fprintf('Model screenshots skipped: %s\n', e.message);
end
end
