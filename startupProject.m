function startupProject
%STARTUPPROJECT Initialise MATLAB paths for this repository (session only).
%   Locates the repo root from this file's own location and adds an
%   explicit, non-recursive list of project folders. Safe to run repeatedly.
%   Does not add legacy/, data/, results/ or any folder recursively.
%
%   Repeatable: addpath on a folder already on the path moves it to the top
%   instead of duplicating it. Nothing is saved (no savepath), no cd, no clear.

    thisFile    = mfilename('fullpath');   % e.g. <root>\startupProject (no .m)
    projectRoot = fileparts(thisFile);     % strip the file name -> the root folder

    % Explicit list, relative to the repo root. Never add legacy/ here.
    relFolders = { ...
        'config', ...
        fullfile('src', 'antenna'), ...
        fullfile('src', 'estimation'), ...
        fullfile('src', 'geometry'), ...
        fullfile('src', 'lqe'), ...
        fullfile('src', 'network'), ...
        fullfile('src', 'rf'), ...
        fullfile('src', 'tracker'), ...
        fullfile('src', 'video') ...
    };

    nAdded = 0;
    for k = 1:numel(relFolders)
        folderPath = fullfile(projectRoot, relFolders{k});
        if isfolder(folderPath)
            addpath(folderPath);            % non-recursive, session only
            nAdded = nAdded + 1;
        else
            warning('startupProject:missingFolder', ...
                'Folder not found, skipped: %s', folderPath);
        end
    end

    fprintf('Project root: %s\n', projectRoot);
    fprintf('Added %d of %d project folders to the path.\n', nAdded, numel(relFolders));
end
