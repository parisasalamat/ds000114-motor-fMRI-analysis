
%% ============================================================
% SPM12 Preprocessing Pipeline
% Dataset: ds000114
% Task: fingerfootlips
% Session: ses-test
% Subjects: sub-01 to sub-10
%
% Pipeline:
% Slice Timing
% -> Realign (Estimate & Reslice)
% -> Coregister (Estimate)
% -> Segment
% -> Normalise (Write)
% -> Smooth
%% ============================================================

clear;
clc;

%% 1. Initialize SPM12

spmDir = 'C:\spm12';
dataDir = 'C:\Users\paris\ds000114-download';

addpath(spmDir);
spm('defaults', 'FMRI');
spm_jobman('initcfg');

%% 2. General settings

nSubjects = 10;

sessionName = 'ses-test';
taskName = 'fingerfootlips';

tpmFile = fullfile(spmDir, 'tpm', 'TPM.nii');

if ~isfolder(dataDir)
    error('Dataset directory does not exist: %s', dataDir);
end

if ~isfile(tpmFile)
    error('SPM TPM file not found: %s', tpmFile);
end

%% 3. Loop over subjects

for s = 1:10

    subjectID = sprintf('sub-%02d', s);

    fprintf('\n');
    fprintf('============================================\n');
    fprintf('Processing %s\n', subjectID);
    fprintf('============================================\n');

    try

        %% 3.1 Subject directories

        subjectDir = fullfile(dataDir, subjectID, sessionName);

        funcDir = fullfile(subjectDir, 'func');
        anatDir = fullfile(subjectDir, 'anat');

        funcFile = fullfile(funcDir, ...
            sprintf('%s_%s_task-%s_bold.nii', ...
            subjectID, sessionName, taskName));

        t1File = fullfile(anatDir, ...
            sprintf('%s_%s_T1w.nii', ...
            subjectID, sessionName));

        %% 3.2 Check input files

        if ~isfile(funcFile)
            error('Functional file not found: %s', funcFile);
        end

        if ~isfile(t1File)
            error('Anatomical file not found: %s', t1File);
        end

        fprintf('Functional image: %s\n', funcFile);
        fprintf('T1 image: %s\n', t1File);

        %% 3.3 Read all volumes of the 4D functional image

        scans = spm_select('ExtFPList', ...
            funcDir, ...
            ['^' subjectID '_' sessionName ...
            '_task-' taskName '_bold\.nii$'], ...
            Inf);

        scans = cellstr(scans);

        if isempty(scans)
            error('No functional volumes found for %s', subjectID);
        end

        fprintf('Number of functional volumes: %d\n', numel(scans));

        %% ====================================================
        % 4. SLICE TIMING
        %% ====================================================

        matlabbatch = {};

        matlabbatch{1}.spm.temporal.st.scans = {scans};

        matlabbatch{1}.spm.temporal.st.nslices = 30;
        matlabbatch{1}.spm.temporal.st.tr = 2.5;
        matlabbatch{1}.spm.temporal.st.ta = 2.41666666666667;

        matlabbatch{1}.spm.temporal.st.so = ...
            [1 3 5 7 9 11 13 15 17 19 21 23 25 27 29 ...
             2 4 6 8 10 12 14 16 18 20 22 24 26 28 30];

        matlabbatch{1}.spm.temporal.st.refslice = 15;
        matlabbatch{1}.spm.temporal.st.prefix = 'a';

        %% ====================================================
        % 5. REALIGN: ESTIMATE & RESLICE
        %% ====================================================

        matlabbatch{2}.spm.spatial.realign.estwrite.data{1}(1) = ...
            cfg_dep( ...
            'Slice Timing: Slice Timing Corr. Images (Sess 1)', ...
            substruct('.', 'val', '{}', {1}, ...
                      '.', 'val', '{}', {1}, ...
                      '.', 'val', '{}', {1}), ...
            substruct('()', {1}, '.', 'files'));

        matlabbatch{2}.spm.spatial.realign.estwrite.eoptions.quality = 0.9;
        matlabbatch{2}.spm.spatial.realign.estwrite.eoptions.sep = 4;
        matlabbatch{2}.spm.spatial.realign.estwrite.eoptions.fwhm = 5;
        matlabbatch{2}.spm.spatial.realign.estwrite.eoptions.rtm = 1;
        matlabbatch{2}.spm.spatial.realign.estwrite.eoptions.interp = 2;
        matlabbatch{2}.spm.spatial.realign.estwrite.eoptions.wrap = [0 0 0];
        matlabbatch{2}.spm.spatial.realign.estwrite.eoptions.weight = '';

        matlabbatch{2}.spm.spatial.realign.estwrite.roptions.which = [2 1];
        matlabbatch{2}.spm.spatial.realign.estwrite.roptions.interp = 4;
        matlabbatch{2}.spm.spatial.realign.estwrite.roptions.wrap = [0 0 0];
        matlabbatch{2}.spm.spatial.realign.estwrite.roptions.mask = 1;
        matlabbatch{2}.spm.spatial.realign.estwrite.roptions.prefix = 'r';

        %% ====================================================
        % 6. COREGISTER: ESTIMATE ONLY
        %% ====================================================

        matlabbatch{3}.spm.spatial.coreg.estimate.ref(1) = ...
            cfg_dep( ...
            'Realign: Estimate & Reslice: Mean Image', ...
            substruct('.', 'val', '{}', {2}, ...
                      '.', 'val', '{}', {1}, ...
                      '.', 'val', '{}', {1}, ...
                      '.', 'val', '{}', {1}), ...
            substruct('.', 'rmean'));

        % Original T1 image as source
        matlabbatch{3}.spm.spatial.coreg.estimate.source = ...
            {[t1File ',1']};

        matlabbatch{3}.spm.spatial.coreg.estimate.other = {''};

        matlabbatch{3}.spm.spatial.coreg.estimate.eoptions.cost_fun = 'nmi';
        matlabbatch{3}.spm.spatial.coreg.estimate.eoptions.sep = [4 2];

        matlabbatch{3}.spm.spatial.coreg.estimate.eoptions.tol = ...
            [0.02 0.02 0.02 ...
             0.001 0.001 0.001 ...
             0.01 0.01 0.01 ...
             0.001 0.001 0.001];

        matlabbatch{3}.spm.spatial.coreg.estimate.eoptions.fwhm = [7 7];

        %% ====================================================
        % 7. SEGMENT
        %% ====================================================

        % IMPORTANT:
        % Estimate updates the spatial header of the original T1.
        % Therefore, Segment uses the original T1 file directly.

        matlabbatch{4}.spm.spatial.preproc.channel.vols = ...
            {[t1File ',1']};

        matlabbatch{4}.spm.spatial.preproc.channel.biasreg = 0.001;
        matlabbatch{4}.spm.spatial.preproc.channel.biasfwhm = 60;

        % Save bias-corrected image = Yes
        % Save bias field = No
        matlabbatch{4}.spm.spatial.preproc.channel.write = [1 0];

        % Tissue 1: Grey Matter
        matlabbatch{4}.spm.spatial.preproc.tissue(1).tpm = ...
            {[tpmFile ',1']};
        matlabbatch{4}.spm.spatial.preproc.tissue(1).ngaus = 1;
        matlabbatch{4}.spm.spatial.preproc.tissue(1).native = [1 0];
        matlabbatch{4}.spm.spatial.preproc.tissue(1).warped = [0 0];

        % Tissue 2: White Matter
        matlabbatch{4}.spm.spatial.preproc.tissue(2).tpm = ...
            {[tpmFile ',2']};
        matlabbatch{4}.spm.spatial.preproc.tissue(2).ngaus = 1;
        matlabbatch{4}.spm.spatial.preproc.tissue(2).native = [1 0];
        matlabbatch{4}.spm.spatial.preproc.tissue(2).warped = [0 0];

        % Tissue 3: CSF
        matlabbatch{4}.spm.spatial.preproc.tissue(3).tpm = ...
            {[tpmFile ',3']};
        matlabbatch{4}.spm.spatial.preproc.tissue(3).ngaus = 2;
        matlabbatch{4}.spm.spatial.preproc.tissue(3).native = [1 0];
        matlabbatch{4}.spm.spatial.preproc.tissue(3).warped = [0 0];

        % Tissue 4
        matlabbatch{4}.spm.spatial.preproc.tissue(4).tpm = ...
            {[tpmFile ',4']};
        matlabbatch{4}.spm.spatial.preproc.tissue(4).ngaus = 3;
        matlabbatch{4}.spm.spatial.preproc.tissue(4).native = [1 0];
        matlabbatch{4}.spm.spatial.preproc.tissue(4).warped = [0 0];

        % Tissue 5
        matlabbatch{4}.spm.spatial.preproc.tissue(5).tpm = ...
            {[tpmFile ',5']};
        matlabbatch{4}.spm.spatial.preproc.tissue(5).ngaus = 4;
        matlabbatch{4}.spm.spatial.preproc.tissue(5).native = [1 0];
        matlabbatch{4}.spm.spatial.preproc.tissue(5).warped = [0 0];

        % Tissue 6
        matlabbatch{4}.spm.spatial.preproc.tissue(6).tpm = ...
            {[tpmFile ',6']};
        matlabbatch{4}.spm.spatial.preproc.tissue(6).ngaus = 2;
        matlabbatch{4}.spm.spatial.preproc.tissue(6).native = [0 0];
        matlabbatch{4}.spm.spatial.preproc.tissue(6).warped = [0 0];

        % Deformation settings
        matlabbatch{4}.spm.spatial.preproc.warp.mrf = 1;
        matlabbatch{4}.spm.spatial.preproc.warp.cleanup = 1;

        matlabbatch{4}.spm.spatial.preproc.warp.reg = ...
            [0 0.001 0.5 0.05 0.2];

        matlabbatch{4}.spm.spatial.preproc.warp.affreg = 'mni';
        matlabbatch{4}.spm.spatial.preproc.warp.fwhm = 0;
        matlabbatch{4}.spm.spatial.preproc.warp.samp = 3;

        % Forward deformation field
        matlabbatch{4}.spm.spatial.preproc.warp.write = [0 1];

        matlabbatch{4}.spm.spatial.preproc.warp.vox = NaN;
        matlabbatch{4}.spm.spatial.preproc.warp.bb = ...
            [NaN NaN NaN
             NaN NaN NaN];

        %% ====================================================
        % 8. NORMALISE: WRITE
        %% ====================================================

        matlabbatch{5}.spm.spatial.normalise.write.subj.def(1) = ...
            cfg_dep( ...
            'Segment: Forward Deformations', ...
            substruct('.', 'val', '{}', {4}, ...
                      '.', 'val', '{}', {1}, ...
                      '.', 'val', '{}', {1}), ...
            substruct('.', 'fordef', '()', {':'}));

        matlabbatch{5}.spm.spatial.normalise.write.subj.resample(1) = ...
            cfg_dep( ...
            'Realign: Estimate & Reslice: Resliced Images (Sess 1)', ...
            substruct('.', 'val', '{}', {2}, ...
                      '.', 'val', '{}', {1}, ...
                      '.', 'val', '{}', {1}, ...
                      '.', 'val', '{}', {1}), ...
            substruct('.', 'sess', '()', {1}, '.', 'rfiles'));

        matlabbatch{5}.spm.spatial.normalise.write.woptions.bb = ...
            [-78 -112 -70
              78   76  85];

        matlabbatch{5}.spm.spatial.normalise.write.woptions.vox = [2 2 2];
        matlabbatch{5}.spm.spatial.normalise.write.woptions.interp = 4;
        matlabbatch{5}.spm.spatial.normalise.write.woptions.prefix = 'w';

        %% ====================================================
        % 9. SMOOTH
        %% ====================================================

        matlabbatch{6}.spm.spatial.smooth.data(1) = ...
            cfg_dep( ...
            'Normalise: Write: Normalised Images (Subj 1)', ...
            substruct('.', 'val', '{}', {5}, ...
                      '.', 'val', '{}', {1}, ...
                      '.', 'val', '{}', {1}, ...
                      '.', 'val', '{}', {1}), ...
            substruct('()', {1}, '.', 'files'));

        matlabbatch{6}.spm.spatial.smooth.fwhm = [8 8 8];
        matlabbatch{6}.spm.spatial.smooth.dtype = 0;
        matlabbatch{6}.spm.spatial.smooth.im = 0;
        matlabbatch{6}.spm.spatial.smooth.prefix = 's';

        %% ====================================================
        % 10. RUN PREPROCESSING
        %% ====================================================

        fprintf('Running preprocessing for %s ...\n', subjectID);

        spm_jobman('run', matlabbatch);

        fprintf('SUCCESS: %s completed.\n', subjectID);

        % Save a copy of the batch for reproducibility
        batchFile = fullfile(subjectDir, ...
            [subjectID '_preprocessing_batch.mat']);

        save(batchFile, 'matlabbatch');

    catch ME

        fprintf(2, '\nERROR while processing %s:\n', subjectID);
        fprintf(2, '%s\n', ME.message);

        % Save error information
        errorFile = fullfile(dataDir, ...
            [subjectID '_preprocessing_error.txt']);

        fid = fopen(errorFile, 'w');

        if fid ~= -1
            fprintf(fid, '%s\n', getReport(ME, 'extended'));
            fclose(fid);
        end

        % Continue with the next subject
        continue;

    end

end

fprintf('\n============================================\n');
fprintf('ALL SUBJECTS PROCESSED.\n');
fprintf('============================================\n');
