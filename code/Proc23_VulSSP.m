clear; clc;
addpath(genpath('./'));

%% ===== 路径 =====
Path_SenSSP  = '../output/21_SenSSP/';     % 20年敏感性
Path_CapaSSP = '../output/22_CapaSSP/';    % 20年适应力
Path_VulSSP  = '../output/23_VulSSP/';     % 20年脆弱性输出

system(['rm -rf ',Path_VulSSP]);
system(['mkdir -p ',Path_VulSSP]);

%% ===== 模型 与 SSP =====
ModeList = {'CMCC-ESM2','CNRM-ESM2-1','IPSL-CM6A-LR','MPI-ESM1-2-HR'};
SSPList  = {'ssp126','ssp245','ssp370','ssp585'};

%% ===== 20 年段 =====
Periods = [
    1980 2000;
    2001 2020;
    2021 2040;
    2041 2060;
    2061 2080;
    2081 2100];

%% ===== 干旱等级（与 Sen、Capa 保持一致）=====
LevelNames = {'Moderate','Severe','Extreme'};

%% ==========================================================
%%                  主 循 环：模型 × SSP
%% ==========================================================
for m = 1:numel(ModeList)
    ModeName = ModeList{m};
 
    for s = 1:numel(SSPList)
        SSPName = SSPList{s};
       
        % 输出路径
        OutDir = [Path_VulSSP, ModeName, '/', SSPName, '/'];
        system(['mkdir -p ', OutDir]);

        %% ===== 遍历 20 年段 =====
        for p = 1:size(Periods,1)
            yr1 = Periods(p,1);
            yr2 = Periods(p,2);

            %% ===== 三个干旱等级 =====
            for lv = 1:numel(LevelNames)

                LvName = LevelNames{lv};

                %% ===== 读取敏感性 ====
                SenFile = [Path_SenSSP, ModeName, '/', SSPName, '/', ...
                    'Sen_',LvName,'_',num2str(yr1),'_',num2str(yr2),'.mat'];

                SenData = load(SenFile);
                SenMap  = SenData.SenMap;

                %% ===== 读取适应力 ====
                CapaFile = [Path_CapaSSP, ModeName, '/', SSPName, '/', ...
                    'Capa_',LvName,'_',num2str(yr1),'_',num2str(yr2),'.mat'];

                CapaData = load(CapaFile);
                CapaMap  = CapaData.CapaMap;

                %% ===== 计算脆弱性 V = S × (1 - C) =====
                VMap = SenMap .* (1 - CapaMap);
                VMap(~isfinite(VMap)) = nan;

                %% ===== 保存 =====
                OutFile = [OutDir,'Vul_',LvName,'_',num2str(yr1),'_',num2str(yr2),'.mat'];

                save(OutFile,'VMap','-v7.3');

                disp(['Saved → ', OutFile]);

            end
        end
    end
end

disp('=== ALL DONE (Vulnerability SSP) ===');
