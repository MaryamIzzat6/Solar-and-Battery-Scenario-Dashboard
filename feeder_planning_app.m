function feeder_planning_app
% Interactive MATPOWER scenario runner for case33bw.
% Requires MATLAB with uifigure support and MATPOWER on the path.
% Synthetic/test inputs only. Branch MVA limits are illustrative proxies.
appFolder = fileparts(mfilename('fullpath'));
lastResults = table(); lastSettings = struct(); busy = false;
f = uifigure('Name','Feeder Planning | MATLAB + MATPOWER', ...
    'Position',[100 100 1180 780]);
g = uigridlayout(f,[1 2]); g.ColumnWidth={290,'1x'};
left=uigridlayout(g,[18 1]); left.RowHeight={35,35,22,32,22,32,22,32,22,32,22,32,35,35,35,35,'1x',35};
uilabel(left,'Text','Feeder scenario runner','FontSize',19,'FontWeight','bold');
uilabel(left,'Text','33-bus test feeder | active-power solar');
uilabel(left,'Text','Solar bus IDs (comma-separated)');
buses=uieditfield(left,'text','Value','18,33');
uilabel(left,'Text','Capacity per site, MW (same order)');
caps=uieditfield(left,'text','Value','0.6,0.6');
uilabel(left,'Text','Capacity multipliers (batch scenarios)');
scales=uieditfield(left,'text','Value','0,0.5,1,1.5');
uilabel(left,'Text','Lower / upper voltage limits (pu)');
volts=uieditfield(left,'text','Value','0.95,1.05');
uilabel(left,'Text','Illustrative MVA multiplier / floor');
ratings=uieditfield(left,'text','Value','1.5,1');
choose=uibutton(left,'Text','Choose hourly profile CSV','ButtonPushedFcn',@chooseProfile);
runButton=uibutton(left,'Text','Run batch study','ButtonPushedFcn',@runBatch);
cancelButton=uibutton(left,'Text','Stop after current hour','Enable','off','ButtonPushedFcn',@cancelRun);
exportButton=uibutton(left,'Text','Export last completed batch','Enable','off','ButtonPushedFcn',@exportRun);
status=uitextarea(left,'Editable','off','Value',{'Ready. Select a CSV with LoadFactor and SolarFactor columns.','Optional Time column.','No maximum hosting capacity or connection approval is implied.'});
uilabel(left,'Text','Solver: MATPOWER runpf');
right=uigridlayout(g,[5 1]);right.RowHeight={55,30,220,180,'1x'};
uitextarea(right,'Editable','off','Value',{'Test-network prototype. Synthetic profiles and illustrative branch MVA limits.','Baseline violations are reported separately. New settings run actual power flows.'});
scenarioMenu=uidropdown(right,'Items',{'No completed run'},'ValueChangedFcn',@drawScenario);
ax=uiaxes(right);title(ax,'Voltage envelope by hour');xlabel(ax,'Profile row');ylabel(ax,'Voltage (pu)');
ax2=uiaxes(right);title(ax2,'Highest loading against assumed MVA limits');xlabel(ax2,'Profile row');ylabel(ax2,'Loading (%)');
summaryTable=uitable(right);
profilePath='';stopRequested=false;

    function chooseProfile(~,~)
        [file,folder]=uigetfile('*.csv','Select hourly demand and solar fractions',appFolder);
        if isequal(file,0),return;end
        profilePath=fullfile(folder,file);
        status.Value={['Profile: ' file],'Click Run batch study.'};
    end
    function a=numbers(s)
        pieces=split(string(s),',');a=str2double(strtrim(pieces));a=a(:);
        assert(~isempty(a)&&all(isfinite(a)),'Use comma-separated finite numbers.');
    end
    function cancelRun(~,~)
        stopRequested=true;status.Value={'Stopping. Partial results will not replace your last completed batch.'};
    end
    function runBatch(~,~)
        if busy,return;end
        try
            assert(exist('runpf','file')==2,'Add MATPOWER to your MATLAB path first.');
            assert(~isempty(profilePath),'Choose a profile CSV first.');
            ids=numbers(buses.Value);capacity=numbers(caps.Value);mult=numbers(scales.Value);
            vlim=numbers(volts.Value);rate=numbers(ratings.Value);
            assert(numel(ids)==numel(capacity),'Provide one capacity per solar bus.');
            assert(numel(unique(ids))==numel(ids),'Solar bus IDs must be unique.');
            assert(all(ids==fix(ids))&&all(capacity>=0),'Use integer bus IDs and nonnegative capacities.');
            assert(all(mult>=0)&&numel(unique(mult))==numel(mult),'Use unique nonnegative multipliers.');
            mult=unique([0;mult]); % Always include the no-added-solar baseline.
            assert(numel(vlim)==2&&vlim(1)>0&&vlim(1)<vlim(2),'Enter valid lower and upper voltage limits.');
            assert(numel(rate)==2&&all(rate>0),'Enter positive MVA multiplier and floor.');
            p=readtable(profilePath);
            assert(all(ismember({'LoadFactor','SolarFactor'},p.Properties.VariableNames)), ...
                'CSV must have LoadFactor and SolarFactor columns.');
            assert(height(p)>0&&all(isfinite(p.LoadFactor)&p.LoadFactor>=0),'Invalid demand fractions.');
            assert(all(isfinite(p.SolarFactor)&p.SolarFactor>=0&p.SolarFactor<=1),'Solar fractions must be 0 to 1.');
            m0=loadcase('case33bw');[found,rows]=ismember(ids,m0.bus(:,1));
            assert(all(found)&&all(m0.bus(rows,2)~=3),'Choose existing non-slack buses.');
            opt=mpoption('verbose',0,'out.all',0);base=runpf(m0,opt);
            assert(base.success,'Original full-load baseline failed.');
            active=m0.branch(:,11)>0;
            baseFlow=max(hypot(base.branch(:,14),base.branch(:,15)),hypot(base.branch(:,16),base.branch(:,17)));
            limits=max(rate(1)*baseFlow,rate(2));
        catch ME
            uialert(f,ME.message,'Check study inputs');return
        end
        busy=true;stopRequested=false;runButton.Enable='off';choose.Enable='off';cancelButton.Enable='on';
        cleanup=onCleanup(@restoreControls); %#ok<NASGU>
        n=height(p);ns=numel(mult);N=n*ns;
        ScenarioMultiplier=repelem(mult,n);ProfileRow=repmat((1:n)',ns,1);
        Converged=false(N,1);MinVoltagePU=nan(N,1);MaxVoltagePU=nan(N,1);
        LowVoltageBuses=nan(N,1);HighVoltageBuses=nan(N,1);PeakLoadingPct=nan(N,1);
        LinesAboveLimit=nan(N,1);ErrorMessage=strings(N,1);
        try
            for s=1:ns
                for h=1:n
                    j=(s-1)*n+h;
                    if stopRequested,return;end
                    m=m0;m.bus(:,3:4)=m0.bus(:,3:4)*p.LoadFactor(h);
                    m.bus(rows,3)=m.bus(rows,3)-capacity*mult(s)*p.SolarFactor(h);
                    try
                        r=runpf(m,opt);
                        assert(r.success,'Power flow did not converge.');
                        v=r.bus(:,8);flow=max(hypot(r.branch(:,14),r.branch(:,15)),hypot(r.branch(:,16),r.branch(:,17)));
                        MinVoltagePU(j)=min(v);MaxVoltagePU(j)=max(v);
                        LowVoltageBuses(j)=sum(v<vlim(1));HighVoltageBuses(j)=sum(v>vlim(2));
                        loading=100*flow(active)./limits(active);PeakLoadingPct(j)=max(loading);
                        LinesAboveLimit(j)=sum(loading>100);Converged(j)=true;
                    catch ME
                        ErrorMessage(j)=string(ME.message);
                    end
                    if mod(j,100)==0||j==N
                        status.Value={sprintf('Completed %d / %d power flows',j,N),sprintf('Multiplier: %.3g',mult(s))};drawnow;
                    end
                end
            end
            results=table(ScenarioMultiplier,ProfileRow,Converged,MinVoltagePU,MaxVoltagePU, ...
                LowVoltageBuses,HighVoltageBuses,PeakLoadingPct,LinesAboveLimit,ErrorMessage);
            results.LoadFactor=repmat(p.LoadFactor,ns,1);results.SolarFactor=repmat(p.SolarFactor,ns,1);
            results.TotalSolarMW=ScenarioMultiplier.*sum(capacity).*results.SolarFactor;
            if ismember('Time',p.Properties.VariableNames),results.Time=repmat(p.Time,ns,1);end
            baseline=results(1:n,:);results.BaselineConverged=repmat(baseline.Converged,ns,1);
            results.BaselineLowVoltageBuses=repmat(baseline.LowVoltageBuses,ns,1);
            results.BaselineHighVoltageBuses=repmat(baseline.HighVoltageBuses,ns,1);
            results.BaselineLinesAboveLimit=repmat(baseline.LinesAboveLimit,ns,1);
            lastResults=results;
            lastSettings=struct('CaseName','case33bw','SolarBuses',ids,'CapacityMWPerSite',capacity, ...
                'Multipliers',mult,'VoltageLimitsPU',vlim,'RatingMultiplierAndFloor',rate, ...
                'AssumedLimitsMVA',limits,'ProfilePath',profilePath,'Profiles',p, ...
                'CreatedAt',datetime('now'),'MATLABVersion',version, ...
                'Method','Balanced AC power flow; active-power injection; illustrative MVA limits');
            scenarioMenu.Items=cellstr(compose('Capacity multiplier %.3g',mult));
            scenarioMenu.ItemsData=mult';scenarioMenu.Value=mult(end);exportButton.Enable='on';
            drawScenario();status.Value={sprintf('Finished %d power flows.',N), ...
                'Export includes raw results, baseline comparisons, profiles and settings.', ...
                'Failure and violation counts are separate. Review baseline violations before interpreting results.'};
        catch ME
            uialert(f,ME.message,'Study interrupted');
        end
    end
    function restoreControls
        busy=false;runButton.Enable='on';choose.Enable='on';cancelButton.Enable='off';
    end
    function drawScenario(~,~)
        if isempty(lastResults),return;end
        r=lastResults(lastResults.ScenarioMultiplier==scenarioMenu.Value,:);
        b=lastResults(lastResults.ScenarioMultiplier==0,:);
        cla(ax);plot(ax,r.ProfileRow,r.MinVoltagePU,'Color',[0 .48 .42]);hold(ax,'on');
        plot(ax,r.ProfileRow,r.MaxVoltagePU,'Color',[.2 .4 .7]);
        plot(ax,b.ProfileRow,b.MinVoltagePU,'--','Color',[.7 .5 .3]);
        yline(ax,lastSettings.VoltageLimitsPU(1),'--r');yline(ax,lastSettings.VoltageLimitsPU(2),'--r');hold(ax,'off');
        legend(ax,{'Minimum','Maximum','No-solar minimum'},'Location','best');
        cla(ax2,'reset');
        plot(ax2,r.ProfileRow,r.PeakLoadingPct,'LineWidth',1.5);
        yline(ax2,100,'--r');
        axis(ax2,'auto');
        xlabel(ax2,'Profile row');
        ylabel(ax2,'Loading (%)');
        grid(ax2,'on');
        drawnow;
        title(ax2,'Peak loading against illustrative MVA limits');
        summaryTable.Data=makeSummary();
    end
    function t=makeSummary
        mult=lastSettings.Multipliers;FailedHours=zeros(size(mult));LowVoltageHours=FailedHours;
        HighVoltageHours=FailedHours;OverloadHours=FailedHours;StrictPassingHours=FailedHours;
        NewLowVoltageHours=FailedHours;
        for s=1:numel(mult)
            r=lastResults(lastResults.ScenarioMultiplier==mult(s),:);
            FailedHours(s)=sum(~r.Converged);LowVoltageHours(s)=sum(r.Converged&r.LowVoltageBuses>0);
            HighVoltageHours(s)=sum(r.Converged&r.HighVoltageBuses>0);OverloadHours(s)=sum(r.Converged&r.LinesAboveLimit>0);
            StrictPassingHours(s)=sum(r.Converged&r.LowVoltageBuses==0&r.HighVoltageBuses==0&r.LinesAboveLimit==0);
            NewLowVoltageHours(s)=sum(r.Converged&r.BaselineConverged&r.BaselineLowVoltageBuses==0&r.LowVoltageBuses>0);
        end
        t=table(mult,FailedHours,LowVoltageHours,HighVoltageHours,OverloadHours,StrictPassingHours,NewLowVoltageHours, ...
            'VariableNames',{'CapacityMultiplier','FailedHours','LowVoltageHours','HighVoltageHours', ...
            'OverloadHours','StrictPassingHours','NewLowVoltageHours'});
    end
    function exportRun(~,~)
        if isempty(lastResults),return;end
        folder=uigetdir(appFolder,'Choose export parent folder');if isequal(folder,0),return;end
        folder=fullfile(folder,['study_' char(datetime('now','Format','yyyyMMdd_HHmmss'))]);mkdir(folder);
        writetable(lastResults,fullfile(folder,'hourly_results.csv'));
        writetable(makeSummary(),fullfile(folder,'scenario_summary.csv'));
        writetable(lastSettings.Profiles,fullfile(folder,'input_profiles.csv'));
        settings=lastSettings;results=lastResults;save(fullfile(folder,'study.mat'),'settings','results');
        exportgraphics(ax,fullfile(folder,'voltage.png'));exportgraphics(ax2,fullfile(folder,'loading.png'));
        writelines(["Test-feeder study. Not a utility interconnection assessment."; ...
            "Branch limits are illustrative MVA proxies, not equipment ratings."; ...
            "Summary counts exclude failed runs; failures are listed separately."; ...
            "NewLowVoltageHours counts new affected hours, not new individual affected buses."; ...
            "Plots show only the selected scenario; CSVs contain the entire batch."],fullfile(folder,'READ_ME.txt'));
        status.Value={['Export saved: ' folder]};
    end
end
