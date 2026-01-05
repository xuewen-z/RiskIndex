clear; clc;
addpath(genpath('./'));

%% ===== 路径 =====
Path_Risk   = '../output/24_RiskSSP/';
Path_Anom   = '../output/25_RiskAnomSSP/';

system(['rm -rf ',Path_Anom]);
system(['mkdir -p ',Path_Anom]);

%% ===== 模型 与 SSP =====
ModeList = {'CMCC-ESM2','CNRM-ESM2-1','IPSL-CM6A-LR','MPI-ESM1-2-HR'};
SSPList  = {'ssp126','ssp245','ssp370','ssp585'};

%% ===== 20 年段 =====
Periods = [
    1980 2000;   % baseline
    2001 2020;
    2021 2040;
    2041 2060;
    2061 2080;
    2081 2100];

baseline_yr1 = 1980; 
baseline_yr2 = 2000;

%% ==========================================================
%%             主循环（模型 × SSP）
%% ==========================================================
for m = 1:numel(ModeList)
    ModeName = ModeList{m};
 
    for s = 1:numel(SSPList)
        SSPName = SSPList{s};

        OutDir = [Path_Anom, ModeName, '/'];
        system(['mkdir -p ',OutDir]);

        %% ===== 读取 baseline 风险 =====
        BaseFile = [Path_Risk, ModeName, '/', ...
            'RiskTotal',SSPName,'_',num2str(baseline_yr1),'_',num2str(baseline_yr2),'.mat'];

        BaseData = load(BaseFile);
        RiskBase = BaseData.RiskTotal;   % 300×720

        %% ===== 遍历 5 个未来时期 =====
        for p = 2:size(Periods,1)

            yr1 = Periods(p,1);
            yr2 = Periods(p,2);

            %% === 读取当前时期 RiskTotal ===
            CurFile = [Path_Risk, ModeName, '/', ...
                'RiskTotal',SSPName, '_',num2str(yr1),'_',num2str(yr2),'.mat'];

            CurData = load(CurFile);
            RiskNow = CurData.RiskTotal;

            %% === anomaly：未来 - 基准期 ===
            RiskAnom = RiskNow - RiskBase;
            RiskAnom(~isfinite(RiskAnom)) = nan;

            %% === 保存 ===
            OutFile = [OutDir,'RiskAnom',SSPName,'_',num2str(yr1),'_',num2str(yr2),'.mat'];
            save(OutFile,'RiskAnom','-v7.3');

            disp(['Saved → ', OutFile]);
        end
    end
end

disp('=== ALL DONE (Risk Spatial Anomaly SSP) ===');
