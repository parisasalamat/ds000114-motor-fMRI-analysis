
%% ============================================================
% First-Level GLM for sub-01 to sub-10
% Dataset: ds000114
% Task: fingerfootlips
% Software: SPM12
%
% Steps:
% 1. Specify 1st-Level
% 2. Model Estimation
% 3. Contrast Manager
%
% Conditions:
% Finger, Foot, Lips
%
% Nuisance regressors:
% 6 motion parameters
%% ============================================================

clear;
clc;

%% 1. Initialize SPM

spmPath = 'C:\spm12';

if ~exist(spmPath, 'dir')
    error('SPM12 directory not found: %s', spmPath);
end

addpath(spmPath);

spm('defaults', 'fmri');
spm_jobman('initcfg');

%% 2. Define dataset path

baseDir = 'C:\Users\paris\ds000114-download';

if ~exist(baseDir, 'dir')
    error('Dataset directory not found: %s', baseDir);
end

%% 3. Subject list

subjects = 1:10;

% For testing only the first subject, use:
% subjects = 1;

%% 4. GLM settings

TR = 2.5;

microtimeResolution = 16;
microtimeOnset = 8;

highPassFilter = 128;

%% 5. Experimental conditions
%
% IMPORTANT:
% These onsets and durations are copied from your original batch.
% Verify them against the events.tsv files before interpreting results.

conditions(1).name = 'Finger';
conditions(1).onset = [10 100 190 280 370];
conditions(1).duration = 15;

conditions(2).name = 'Foot';
conditions(2).onset = [40 130 220 310 400];
conditions(2).duration = 15;

conditions(3).name = 'Lips';
conditions(3).onset = [70 160 250 340 430];
conditions(3).duration = 15;

%% 6. Define contrasts
%
% Expected design matrix:
% 1  Finger
% 2  Foot
% 3  Lips
% 4-9  Six motion regressors
% 10 Constant
%
% Contrast weights for motion regressors and constant = 0.

contrastFinger = [1 0 0 0 0 0 0 0 0 0];

contrastFoot   = [0 1 0 0 0 0 0 0 0 0];

contrastLips   = [0 0 1 0 0 0 0 0 0 0];

%% 7. Subject processing report

successfulSubjects = {};
failedSubjects = {};

%% 8. Process each subject

for s = subjects

    fprintf('\n\n');
    fprintf('============================================\n');
    fprintf('Processing Subject %02d\n', s);
    fprintf('============================================\n');

    %% Subject identifiers

    % Numeric identifier: 01, 02, 03, ...
    subID = sprintf('%02d', s);

    % Folder name: sub-01, sub-02, ...
    subj = ['sub-' subID];

    %% Define folders

    subjDir = fullfile(baseDir, subj);

    funcDir = fullfile(subjDir, 'ses-test', 'func');

    outputDir = fullfile( ...
        subjDir, 'ses-test', 'first_level');

    %% Check subject directory

    if ~exist(subjDir, 'dir')

        warning('Subject directory not found: %s', subjDir);

        failedSubjects{end+1} = subj;
        continue;

    end

    %% Check functional directory

    if ~exist(funcDir, 'dir')

        warning('Functional folder not found: %s', funcDir);

        failedSubjects{end+1} = subj;
        continue;

    end

    %% ========================================================
    % Find preprocessed functional image
    %% ========================================================

    % Correct filename:
    % swrasub-01_ses-test_task-fingerfootlips_bold.nii

    boldName = sprintf( ...
        'swrasub-%s_ses-test_task-fingerfootlips_bold.nii', ...
        subID);

    boldPath = fullfile(funcDir, boldName);

    fprintf('\nLooking for functional image:\n%s\n', boldPath);

    if ~exist(boldPath, 'file')

        warning('Functional image not found: %s', boldPath);

        failedSubjects{end+1} = subj;
        continue;

    end

    fprintf('Functional image found successfully.\n');

    %% ========================================================
    % Read all volumes from 4D NIfTI
    %% ========================================================

    scanList = spm_select( ...
        'ExtFPList', ...
        funcDir, ...
        ['^' regexptranslate('escape', boldName) '$'], ...
        Inf);

    scans = cellstr(scanList);

    scans = scans(~cellfun('isempty', scans));

    nScans = numel(scans);

    if nScans == 0

        warning('No functional volumes found for %s.', subj);

        failedSubjects{end+1} = subj;
        continue;

    end

    fprintf('Number of functional volumes: %d\n', nScans);

    %% ========================================================
    % Find motion parameter file
    %% ========================================================

    rpFiles = dir(fullfile(subjDir, '**', 'rp_*.txt'));

    if numel(rpFiles) ~= 1

        warning(['Expected exactly one rp_*.txt file for %s, ' ...
                 'but found %d.'], subj, numel(rpFiles));

        failedSubjects{end+1} = subj;
        continue;

    end

    rpFile = fullfile(rpFiles(1).folder, rpFiles(1).name);

    fprintf('\nMotion parameter file:\n%s\n', rpFile);

    %% ========================================================
    % Check motion parameters
    %% ========================================================

    motion = load(rpFile);

    if size(motion, 2) ~= 6

        warning('Motion file must contain exactly 6 columns: %s', rpFile);

        failedSubjects{end+1} = subj;
        continue;

    end

    if size(motion, 1) ~= nScans

        warning(['Motion rows (%d) do not match functional volumes ' ...
                 '(%d) for %s.'], ...
                 size(motion,1), nScans, subj);

        failedSubjects{end+1} = subj;
        continue;

    end

    fprintf('Motion parameters checked successfully.\n');

    fprintf('Motion matrix: %d rows x %d columns\n', ...
        size(motion,1), size(motion,2));

    %% ========================================================
    % Create output directory
    %% ========================================================

    if ~exist(outputDir, 'dir')

        mkdir(outputDir);

    end

    %% ========================================================
    % STEP 1: Specify 1st-Level
    %% ========================================================

    matlabbatch = {};

    matlabbatch{1}.spm.stats.fmri_spec.dir = {outputDir};

    matlabbatch{1}.spm.stats.fmri_spec.timing.units = 'secs';

    matlabbatch{1}.spm.stats.fmri_spec.timing.RT = TR;

    matlabbatch{1}.spm.stats.fmri_spec.timing.fmri_t = ...
        microtimeResolution;

    matlabbatch{1}.spm.stats.fmri_spec.timing.fmri_t0 = ...
        microtimeOnset;

    %% Functional scans

    matlabbatch{1}.spm.stats.fmri_spec.sess.scans = scans;

    %% Conditions

    for c = 1:numel(conditions)

        matlabbatch{1}.spm.stats.fmri_spec.sess.cond(c).name = ...
            conditions(c).name;

        matlabbatch{1}.spm.stats.fmri_spec.sess.cond(c).onset = ...
            conditions(c).onset(:);

        matlabbatch{1}.spm.stats.fmri_spec.sess.cond(c).duration = ...
            conditions(c).duration;

        matlabbatch{1}.spm.stats.fmri_spec.sess.cond(c).tmod = 0;

        matlabbatch{1}.spm.stats.fmri_spec.sess.cond(c).pmod = ...
            struct('name', {}, 'param', {}, 'poly', {});

        matlabbatch{1}.spm.stats.fmri_spec.sess.cond(c).orth = 1;

    end

    %% Multiple regressors: 6 motion parameters

    matlabbatch{1}.spm.stats.fmri_spec.sess.multi = {''};

    matlabbatch{1}.spm.stats.fmri_spec.sess.regress = ...
        struct('name', {}, 'val', {});

    matlabbatch{1}.spm.stats.fmri_spec.sess.multi_reg = ...
        {rpFile};

    %% High-pass filter

    matlabbatch{1}.spm.stats.fmri_spec.sess.hpf = ...
        highPassFilter;

    %% Other model settings

    matlabbatch{1}.spm.stats.fmri_spec.fact = ...
        struct('name', {}, 'levels', {});

    matlabbatch{1}.spm.stats.fmri_spec.bases.hrf.derivs = [0 0];

    matlabbatch{1}.spm.stats.fmri_spec.volt = 1;

    matlabbatch{1}.spm.stats.fmri_spec.global = 'None';

    matlabbatch{1}.spm.stats.fmri_spec.mthresh = 0.8;

    matlabbatch{1}.spm.stats.fmri_spec.mask = {''};

    matlabbatch{1}.spm.stats.fmri_spec.cvi = 'AR(1)';

    %% ========================================================
    % STEP 2: Model Estimation
    %% ========================================================

    matlabbatch{2}.spm.stats.fmri_est.spmmat(1) = ...
        cfg_dep( ...
        'fMRI model specification: SPM.mat File', ...
        substruct('.', 'val', '{}', {1}, ...
                  '.', 'val', '{}', {1}, ...
                  '.', 'val', '{}', {1}), ...
        substruct('.', 'spmmat'));

    matlabbatch{2}.spm.stats.fmri_est.write_residuals = 0;

    matlabbatch{2}.spm.stats.fmri_est.method.Classical = 1;

    %% ========================================================
    % STEP 3: Contrast Manager
    %% ========================================================

    matlabbatch{3}.spm.stats.con.spmmat(1) = ...
        cfg_dep( ...
        'Model estimation: SPM.mat File', ...
        substruct('.', 'val', '{}', {2}, ...
                  '.', 'val', '{}', {1}, ...
                  '.', 'val', '{}', {1}), ...
        substruct('.', 'spmmat'));

    %% Finger > Baseline

    matlabbatch{3}.spm.stats.con.consess{1}.tcon.name = ...
        'Finger > Baseline';

    matlabbatch{3}.spm.stats.con.consess{1}.tcon.weights = ...
        contrastFinger;

    matlabbatch{3}.spm.stats.con.consess{1}.tcon.sessrep = 'none';

    %% Foot > Baseline

    matlabbatch{3}.spm.stats.con.consess{2}.tcon.name = ...
        'Foot > Baseline';

    matlabbatch{3}.spm.stats.con.consess{2}.tcon.weights = ...
        contrastFoot;

    matlabbatch{3}.spm.stats.con.consess{2}.tcon.sessrep = 'none';

    %% Lips > Baseline

    matlabbatch{3}.spm.stats.con.consess{3}.tcon.name = ...
        'Lips > Baseline';

    matlabbatch{3}.spm.stats.con.consess{3}.tcon.weights = ...
        contrastLips;

    matlabbatch{3}.spm.stats.con.consess{3}.tcon.sessrep = 'none';

    matlabbatch{3}.spm.stats.con.delete = 0;

    %% ========================================================
    % RUN BATCH
    %% ========================================================

    try

        fprintf('\nRunning GLM for %s ...\n', subj);

        spm_jobman('run', matlabbatch);

        %% Check output files

        spmMat = fullfile(outputDir, 'SPM.mat');

        con1 = fullfile(outputDir, 'con_0001.nii');
        con2 = fullfile(outputDir, 'con_0002.nii');
        con3 = fullfile(outputDir, 'con_0003.nii');

        if exist(spmMat, 'file') && ...
           exist(con1, 'file') && ...
           exist(con2, 'file') && ...
           exist(con3, 'file')

            fprintf('\nSUCCESS: GLM completed for %s\n', subj);

            fprintf('SPM.mat and all three contrast images found.\n');

            fprintf('Output directory:\n%s\n', outputDir);

            successfulSubjects{end+1} = subj;

        else

            warning('Batch finished, but one or more expected outputs are missing for %s.', subj);

            failedSubjects{end+1} = subj;

        end

    catch ME

        fprintf(2, '\nERROR in %s:\n%s\n', subj, ME.message);

        failedSubjects{end+1} = subj;

        continue;

    end

end

%% ============================================================
% FINAL REPORT
%% ============================================================

fprintf('\n\n');
fprintf('============================================\n');
fprintf('FINAL GLM PROCESSING REPORT\n');
fprintf('============================================\n');

fprintf('\nSuccessful subjects: %d\n', numel(successfulSubjects));

for i = 1:numel(successfulSubjects)

    fprintf('  %s\n', successfulSubjects{i});

end

fprintf('\nFailed subjects: %d\n', numel(failedSubjects));

for i = 1:numel(failedSubjects)

    fprintf('  %s\n', failedSubjects{i});

end

fprintf('\n============================================\n');
fprintf('GLM PROCESSING FINISHED\n');
fprintf('============================================\n');
