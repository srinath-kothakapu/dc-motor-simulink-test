function record_measurement(id, scenario, ok, msg)
%RECORD_MEASUREMENT Appends a measured value to results/measured.tsv.
d = fullfile(project_root(), 'results');
if ~isfolder(d), mkdir(d); end
fid = fopen(fullfile(d, 'measured.tsv'), 'a');
c = onCleanup(@() fclose(fid));
fprintf(fid, '%s\t%s\t%d\t%s\n', id, scenario, ok, msg);
end
