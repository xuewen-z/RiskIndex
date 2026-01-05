clear;clc;
addpath(genpath('./'));

Path_LandCover = '../input/';
Path_SPEI20    = '../output/17_CMIP20yrSPEIts/';      % 20年 SPEI
Path_GPP20     = '../output/18_CMIP20yrGPPts/';       % 20年 GPP
Path_SenSSP    = '../output/21_SenSSP/';

system(['rm -rf ',Path_SenSSP]);
system(['mkdir -p ',Path_SenSSP]);

% ===== 模型与情景 =====
ModeList = {'CMCC-ESM2','CNRM-ESM2-1','IPSL-CM6A-LR','MPI-ESM1-2-HR'};
SSPList  = {'ssp126','ssp245','ssp370','ssp585'};

% ===== 20 年时间段 =====
Periods = [
    1980 2000;
    2001 2020;
    2021 2040;
    2041 2060;
    2061 2080;
    2081 2100];

% ===== 干旱等级 =====（和你 Hazard 一样）
LevelList  = {[-1.5, -1], [-2, -1.5], [-inf, -2]};
LevelNames = {'Moderate','Severe','Extreme'};

% ===== Landcover（用于非自然植被剔除）=====
LCfile = [Path_LandCover,'LCTIGBP_USGS_MCD12Q1_Y10_CMG050DEG_20012010.tif'];
[LandCover, R] = readgeoraster(LCfile);
LandCover = double(LandCover);

for m = 1:numel(ModeList)
    ModeName = ModeList{m};
  
    for s = 1:numel(SSPList)
        SSPName = SSPList{s};
       
        % 输出目录
        OutDir = [Path_SenSSP, ModeName, '/', SSPName,'/'];
        system(['mkdir -p ', OutDir]);

        % ===== 遍历 6 个时间段 =====
        for p = 1:size(Periods,1)

            yr1 = Periods(p,1);
            yr2 = Periods(p,2);

            % ===== 读 SPEI =====
            SPEI_File = [Path_SPEI20, ModeName, '/', ...
                ModeName,'_',SSPName,'_',num2str(yr1),'_',num2str(yr2),'_YrSPEI.mat'];
            load(SPEI_File,'SPEI20yr');   % (row × col × year)

            % ===== 读 GPP =====
            GPP_File = [Path_GPP20, ModeName, '/', ...
                ModeName,'_',SSPName,'_',num2str(yr1),'_',num2str(yr2),'_YrGPP.mat'];
            load(GPP_File,'GPP20yr');

            [nRow,nCol,nYear] = size(SPEI20yr);
            Num = nRow*nCol;

            % reshape 为 (年 × 像元)
            SPEIts = reshape(SPEI20yr, Num, nYear)';
            GPPts  = reshape(GPP20yr, Num, nYear)';

            % ===== 对三个等级分别计算敏感性 =====
            for lv = 1:numel(LevelList)

                Range  = LevelList{lv};
                LvName = LevelNames{lv};

                SenAvg   = nan(1,Num);      % 每像元1个值
                EventCnt = nan(1,Num);

                % ===== 逐像元计算 =====
                for px = 1:Num

                    x = SPEIts(:,px);   % 年 SPEI 序列
                    y = GPPts(:,px);    % 年 GPP 序列

                    if all(isnan(x)) || all(isnan(y)) || std(y)==0
                        continue;
                    end

                 % ===== 计算基线（正常气候期 -1 ≤ SPEI ≤ 1）=====
                    BaseMask = (x >= -1) & (x <= 1) & ~isnan(y);
                    if sum(BaseMask)==0
                        continue;
                    end
                    GPPbase = mean(y(BaseMask),'omitnan');

                    % ===== 找到该等级下的干旱年份 =====
                    Dmask = (x <= Range(2) & x > Range(1)) & ~isnan(y);
                    if sum(Dmask)==0
                        continue;
                    end

                    droughtYears = find(Dmask);
                    Slist = nan(numel(droughtYears),1);

                    % ===== 逐年计算敏感性 =====
                    for k = 1:numel(droughtYears)

                        yr = droughtYears(k);

                        dGPP = abs(y(yr) - GPPbase) / GPPbase;
                        I    = x(yr);

                        if isnan(I) || I==0
                            continue;
                        end

                        Slist(k) = dGPP / abs(I);
                    end

                    Slist = Slist(~isnan(Slist));
                    if ~isempty(Slist)
                        SenAvg(px)   = mean(Slist);
                        EventCnt(px) = numel(Slist);
                    end
                end

                % ===== 还原成空间格点 =====
                SenMap = reshape(SenAvg, nRow, nCol);

                % 剔除非自然植被
                SenMap(LandCover>=11 & LandCover<=17) = nan;

                % ===== 保存 =====
                OutFile = [OutDir,'Sen_',LvName,'_',num2str(yr1),'_',num2str(yr2),'.mat'];

                save(OutFile,'SenMap','-v7.3');

                disp(['Saved → ',OutFile]);
            end
        end
    end
end

disp('=== ALL DONE (Sen Sensitivity) ===');
