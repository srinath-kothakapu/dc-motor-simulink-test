function root = project_root()
%PROJECT_ROOT Folder that contains run_all.m.
root = fileparts(fileparts(mfilename('fullpath')));
end
