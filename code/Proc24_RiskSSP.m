clear;clc;
addpath(genpath('./'));

%% ===== 路径设置 =====
Path_Hazard = '../output/19_HazardSSP/';
Path_Expose = '../output/20_ExposeSSP/';
Path_Vul    = '../output/23_VulSSP/';
Path_Risk   = '../output/24_RiskSSP/';

system(['rm -rf ',Path_Risk]);
system(['mkdir -p ',Path_Risk]);

%% ===== 模型与情景 =====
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

%% ===== 干旱等级 =====
LevelNames = {'Moderate', 'Severe', 'Extreme'};

%% ==========================================================
%%                  主循环（模型 × 情景）
%% ==========================================================
for m = 1:numel(ModeList)
    ModeName = ModeList{m};

    for s = 1:numel(SSPList)
        SSPName = SSPList{s};
    

        OutDir = [Path_Risk, ModeName, '/'];
        system(['mkdir -p ',OutDir]);

        %% ===== 遍历六个时间段 =====
        for p = 1:size(Periods,1)

            yr1 = Periods(p,1);
            yr2 = Periods(p,2);

            %% ===== 载入 20 年暴露 E =====
            Efile = [Path_Expose, ModeName, '/', SSPName, '/', ...
                'Expose_',num2str(yr1),'_',num2str(yr2),'.mat'];

            Edata = load(Efile);
            Emap = Edata.ExposeMap;

            [nRow,nCol] = size(Emap);
            RtotalMap = nan(nRow,nCol,3);

            %% ===== 三个等级的风险计算 =====
            for lv = 1:numel(LevelNames)

                LvName = LevelNames{lv};

                %% 读取 H
                Hfile = [Path_Hazard, ModeName, '/', SSPName, '/', ...
                    'Hazard_',LvName,'_',num2str(yr1),'_',num2str(yr2),'.mat'];
                Hdata = load(Hfile);
                Hmap  = Hdata.Hmap;

                %% 读取 V
                Vfile = [Path_Vul, ModeName, '/', SSPName, '/', ...
                    'Vul_',LvName,'_',num2str(yr1),'_',num2str(yr2),'.mat'];
                Vdata = load(Vfile);
                Vmap  = Vdata.VMap;

                %% === Risk = H × E × V ===
                RiskMap = Hmap .* Emap .* Vmap;
                RiskMap(~isfinite(RiskMap)) = nan;

                %% 保存
                % save([OutDir,'Risk_',LvName,'_',num2str(yr1),'_',num2str(yr2),'.mat'], ...
                %     'RiskMap','-v7.3');
                % 
                % disp(['Saved: Risk ',LvName,' ',num2str(yr1),'–',num2str(yr2)]);

                RtotalMap(:,:,lv) = RiskMap;
            end

            %% ===== 综合风险（三级干旱等级加和）=====
            RiskTotal = sum(RtotalMap,3,'omitnan');

            % 三层均 NaN → 输出 NaN
            allNaNmask = all(isnan(RtotalMap),3);
            RiskTotal(allNaNmask) = NaN;

            %% 保存综合风险
            save([OutDir,'RiskTotal',SSPName,'_',num2str(yr1),'_',num2str(yr2),'.mat'], ...
                'RiskTotal','-v7.3');

            disp(['Saved: RiskTotal ',num2str(yr1),'–',num2str(yr2)]);

        end
    end
end

disp('=== ALL DONE (Risk SSP) ===');
