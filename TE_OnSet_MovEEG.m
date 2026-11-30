clear; clc; close all;

addpath(fullfile(fileparts(mfilename('fullpath')), 'MoCap_helpers'));
addpath '/home/acatalano/Documents/eeglab_current/eeglab2025.0.0'
eeglab;

%% PARAMETERS

basePath = '/home/acatalano/Desktop/HeroesData';
%LV04', 'LV05', 'LV06', 'LV07','LV08', 'LV10', 'LV11','LV12', 'LV13', 'LV14', 'LV15', 'LV16', 'LV17',,'LV20'
subjects =  {'LV18'};


TEST_MOCAP_SUBDIR = 'MocapData';
EEG_SUBDIR        = 'Elastici';
EEG_TAG           = 'TE';

AcqSets   = [1 2];
numShapes = 5;

BASELINE_SEC     = 0.5;
MAX_SEARCH_SEC   = 10;
SPEED_NSIGMA     = 4;
MIN_SUSTAIN      = 3;
MOCAP_HZ_DEFAULT = 60;

%% LOAD OFFSET MATRICES

load(fullfile(basePath,'Elastici/TE1_MOCAP_durations_matrix.mat'),'durations_matrix_TE1Mocap');
load(fullfile(basePath,'Elastici/TE2_MOCAP_durations_matrix.mat'),'durations_matrix_TE2_Mocap');
load(fullfile(basePath,'Elastici/TE1_durations_matrix.mat'),'durations_matrix_TE1');
load(fullfile(basePath,'Elastici/TE2_durations_matrix.mat'),'durations_matrix_TE2');

offset_TE1 = durations_matrix_TE1Mocap - durations_matrix_TE1;
offset_TE2 = durations_matrix_TE2_Mocap - durations_matrix_TE2;

%% SUBJECT LOOP

for j = 1:numel(subjects)

    subject = subjects{j};
    eegFilePath = fullfile(basePath,subject,EEG_SUBDIR);

    nTotal = numShapes*numel(AcqSets);

    trialResults = table(zeros(nTotal,1),zeros(nTotal,1),NaN(nTotal,1),NaN(nTotal,1),NaN(nTotal,1),strings(nTotal,1),false(nTotal,1), ...
        'VariableNames',{'Shape','Acq','Ts_latency_samples','Ts_latency_sec','MvOn_delay_sec','WhichHand','DetectionFailed'});

    EEG_byAcq = cell(1,numel(AcqSets));

    %% ACQUISITION LOOP

    for ai = 1:numel(AcqSets)

        acq = AcqSets(ai);

        fprintf('\n[%s] Loading acquisition %d\n',subject,acq)

        if strcmp(subject,'LV06')
            eegFilename = sprintf('%s_%s%d_final_syntheticTs.set',subject,EEG_TAG,acq);
            EEG = pop_loadset('filename',eegFilename,'filepath',eegFilePath);
            EEG_byAcq{ai} = EEG;

            % FIND Ts EVENTS
            TsIdx = find(strcmp({EEG.event.type},'Ts_synthetic'));

        else
            eegFilename = sprintf('%s_%s%d_final.set',subject,EEG_TAG,acq);
            EEG = pop_loadset('filename',eegFilename,'filepath',eegFilePath);
            EEG_byAcq{ai} = EEG;
            TsIdx = find(strcmp({EEG.event.code},'Ts'));
        end



        % LV06 special case
        if strcmp(subject,'LV06') && acq==2 && numel(TsIdx)>numShapes
            TsIdx = TsIdx(end-numShapes+1:end);
        end

        fprintf('Using %d Ts events\n',numel(TsIdx))

        if numel(TsIdx)~=numShapes
            warning('Incorrect number of Ts events, skipping acquisition')
            continue
        end

        % TRIAL LOOP

        for si=1:numShapes

            shape = si;
            rowIdx = (ai-1)*numShapes + si;

            trialResults.Shape(rowIdx)=shape;
            trialResults.Acq(rowIdx)=acq;

            tsLat = EEG.event(TsIdx(si)).latency;

            trialResults.Ts_latency_samples(rowIdx)=tsLat;
            trialResults.Ts_latency_sec(rowIdx)=(tsLat-1)/EEG.srate;

            % OFFSET

            subjIdx = find(strcmp(subjects,subject));

            if acq==1
                ts_offset = offset_TE1(shape,subjIdx);
            else
                ts_offset = offset_TE2(shape,subjIdx);
            end

            if isnan(ts_offset)
                ts_offset = 0;
            end

            % LOAD MOCAP

            mocapFile = fullfile(basePath,subject,TEST_MOCAP_SUBDIR,sprintf('Shape%dAcq%d.txt',shape,acq));

            if ~isfile(mocapFile)
                trialResults.DetectionFailed(rowIdx)=true;
                continue
            end

            data = readtable(mocapFile);

            timeVec = mocap_getTimeVec(data,MOCAP_HZ_DEFAULT);

            R=[data.rightH_Pos_X data.rightH_Pos_Y data.rightH_Pos_Z];
            L=[data.leftH_Pos_X  data.leftH_Pos_Y  data.leftH_Pos_Z];

            % SPEED

            dt = diff(timeVec);
            dt(dt<=0)=median(dt(dt>0));

            speed_R=[0;vecnorm(diff(R),2,2)./dt];
            speed_L=[0;vecnorm(diff(L),2,2)./dt];

            baseStart = find(timeVec>=ts_offset-BASELINE_SEC,1);
            baseEnd   = find(timeVec>=ts_offset,1);
            searchEnd = find(timeVec<=ts_offset+MAX_SEARCH_SEC,1,'last');

            if isempty(baseStart),baseStart=1;end
            if isempty(baseEnd),baseEnd=baseStart+1;end
            if isempty(searchEnd),searchEnd=length(timeVec);end

            thr_R = mean(speed_R(baseStart:baseEnd)) + SPEED_NSIGMA*std(speed_R(baseStart:baseEnd));
            thr_L = mean(speed_L(baseStart:baseEnd)) + SPEED_NSIGMA*std(speed_L(baseStart:baseEnd));

            % DETECT MOVEMENT

            [onsetTime_R_abs,~]=mocap_detectOnset(speed_R,timeVec,thr_R,baseEnd,searchEnd,MIN_SUSTAIN);
            [onsetTime_L_abs,~]=mocap_detectOnset(speed_L,timeVec,thr_L,baseEnd,searchEnd,MIN_SUSTAIN);

            if ~isnan(onsetTime_R_abs)
                onsetTime_R = onsetTime_R_abs - ts_offset;
            else
                onsetTime_R = NaN;
            end

            if ~isnan(onsetTime_L_abs)
                onsetTime_L = onsetTime_L_abs - ts_offset;
            else
                onsetTime_L = NaN;
            end

            [onsetTime,whichHand] = mocap_pickFirstHand(onsetTime_R,onsetTime_L);

            if isnan(onsetTime)
                trialResults.DetectionFailed(rowIdx)=true;
                continue
            end

            trialResults.MvOn_delay_sec(rowIdx)=onsetTime;
            trialResults.WhichHand(rowIdx)=whichHand;

            fprintf('S%d A%d: %s hand %.3f s\n',shape,acq,whichHand,onsetTime)

            % PLOT TRAJECTORY AND DETECTED ONSET

            figure('Name',sprintf('%s Shape%d Acq%d',subject,shape,acq))

            subplot(1,2,1)
            plot3(R(:,1),R(:,2),R(:,3),'r')
            hold on
            plot3(L(:,1),L(:,2),L(:,3),'b')

            % Ts marker
            ts_time_mocap = ts_offset;
            tsIdx_mocap = find(timeVec>=ts_time_mocap,1);
            plot3(R(tsIdx_mocap,1),R(tsIdx_mocap,2),R(tsIdx_mocap,3),'ko','MarkerSize',10,'LineWidth',2)

            % movement onset marker
            mvIdx = find(timeVec >= ts_offset + onsetTime,1);

            if strcmp(whichHand,'Right')
                plot3(R(mvIdx,1),R(mvIdx,2),R(mvIdx,3),'go','MarkerSize',10,'LineWidth',2)
            else
                plot3(L(mvIdx,1),L(mvIdx,2),L(mvIdx,3),'go','MarkerSize',10,'LineWidth',2)
            end

            grid on
            xlabel('X'); ylabel('Y'); zlabel('Z')
            legend('Right hand','Left hand','Ts','MvOn')

            title('3D trajectory')

            % SPEED PLOT

            subplot(1,2,2)

            plot(timeVec,speed_R,'r')
            hold on
            plot(timeVec,speed_L,'b')

            yline(thr_R,'r--')
            yline(thr_L,'b--')

            xline(ts_offset,'k','Ts')
            xline(ts_offset+onsetTime,'g','MvOn')

            xlabel('Time (s)')
            ylabel('Speed')
            legend('Right speed','Left speed')

            title('Velocity and detection threshold')
            grid on

            drawnow
            % INSERT EVENT

            newEv = EEG_byAcq{ai}.event(TsIdx(si));

            newEv.type='MvOn';
            newEv.code='MvOn';
            newEv.latency = tsLat + onsetTime*EEG.srate;
            newEv.duration = 0;

            EEG_byAcq{ai}.event(end+1)=newEv;

        end
    end

    % SORT EVENTS

    for ai=1:numel(AcqSets)

        EEGout = EEG_byAcq{ai};

        [~,idx]=sort([EEGout.event.latency]);
        EEGout.event=EEGout.event(idx);

        EEGout=eeg_checkset(EEGout);

        EEG_byAcq{ai}=EEGout;

    end

    % INTERACTIVE REVIEW

    fprintf('\n=== Interactive Review ===\n')

    while true

        shapeToPlot = input('Shape (0=exit): ');

        if shapeToPlot==0
            break
        end

        acqToPlot = input('Acq: ');

        rowMask = trialResults.Shape==shapeToPlot & trialResults.Acq==acqToPlot;

        newOnset = input('New onset (seconds after Ts): ');

        if isempty(newOnset)
            continue
        end

        trialResults.MvOn_delay_sec(rowMask)=newOnset;

        ai=find(AcqSets==acqToPlot);
        EEGcorr=EEG_byAcq{ai};

        % find Ts events correctly
        if strcmp(subject,'LV06')
            TsIdx = find(strcmp({EEGcorr.event.type},'Ts_synthetic'));
        else
            TsIdx = find(strcmp({EEGcorr.event.code},'Ts'));
        end

        if numel(TsIdx)>numShapes
            TsIdx=TsIdx(end-numShapes+1:end);
        end

        tsLat=EEGcorr.event(TsIdx(shapeToPlot)).latency;

        % REMOVE OLD MvOn

        mvIdx = find(strcmp({EEGcorr.event.type},'MvOn'));

        for k = mvIdx
            if abs(EEGcorr.event(k).latency - tsLat) < EEGcorr.srate*10
                EEGcorr.event(k) = [];
                break
            end
        end

        % INSERT CORRECTED EVENT

        newEv = EEGcorr.event(TsIdx(shapeToPlot));
        newEv.type = 'MvOn';
        newEv.code = 'MvOn';
        newEv.latency = tsLat + newOnset*EEGcorr.srate;
        newEv.duration = 0;

        EEGcorr.event(end+1) = newEv;

        % SORT

        [~,idx]=sort([EEGcorr.event.latency]);
        EEGcorr.event=EEGcorr.event(idx);

        EEGcorr=eeg_checkset(EEGcorr);

        EEG_byAcq{ai}=EEGcorr;

        fprintf('Corrected event inserted\n')

    end

    % SAVE DATASETS

    for ai=1:numel(AcqSets)

        acq=AcqSets(ai);

        EEGout=EEG_byAcq{ai};

        saveName=sprintf('%s_%s%d_MvOn.set',subject,EEG_TAG,acq);

        pop_saveset(EEGout,'filename',saveName,'filepath',eegFilePath);

        fprintf('Saved %s\n',saveName)

    end

    assignin('base','trialResults_test',trialResults)

    fprintf('Finished subject %s\n',subject)

end