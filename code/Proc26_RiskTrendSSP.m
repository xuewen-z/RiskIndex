clear; clc;
addpath(genpath('./'));

%% ===== 输入输出路径 =====
Path_Risk = '../output/24_RiskSSP/';
Path_Trend = '../output/26_RiskTrendSSP/';

system(['rm -rf ',Path_Trend]);
system(['mkdir -p ',Path_Trend]);

%% ===== 模型 与 SSP =====
ModeList = {'CMCC-ESM2','CNRM-ESM2-1','IPSL-CM6A-LR','MPI-ESM1-2-HR'};
SSPList  = {'ssp126','ssp245','ssp370','ssp585'};

%% ===== 时间段（6 段）=====
Periods = [
    1980 2000;
    2001 2020;
    2021 2040;
    2041 2060;
    2061 2080;
    2081 2100];

nP = size(Periods,1);   % 6 段

%% ==========================================================
%%                主循环：模型 × SSP
%% ==========================================================
for m = 1:numel(ModeList)
    ModeName = ModeList{m};
   
    for s = 1:numel(SSPList)
        SSPName = SSPList{s};
      
        RiskMean = nan(nP,1);   % 每个时间段的区域均值

        %% ===== 逐 6 个时期读取 RiskTotal =====
        for p = 1:nP

            yr1 = Periods(p,1);
            yr2 = Periods(p,2);

            File = [Path_Risk, ModeName, '/', ...
                 'RiskTotal',SSPName, '_',num2str(yr1),'_',num2str(yr2),'.mat'];

            Data = load(File);
            Map = Data.RiskTotal;

            % 区域平均
            RiskMean(p) = mean(Map(:),'omitnan');
        end

        %% ===== anomaly 相对基准期 =====
        Baseline = RiskMean(1);   % 1980–2000
        RiskTrendAnom = RiskMean - Baseline;

        %% ===== 保存该模型 × SSP 的时间趋势 =====
        OutFile = [Path_Trend, ModeName,'_',SSPName,'_Trend.mat'];

        save(OutFile, 'RiskMean','RiskTrendAnom','-v7.3');

        disp(['Saved → ', OutFile]);
    end
end

disp('=== ALL DONE (Risk Time Trend SSP) ===');
