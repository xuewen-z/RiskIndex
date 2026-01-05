clear;clc;

addpath(genpath('./'));

Path_LandCover = '../input/';
Path_SPEIts = '../output/17_CMIP20yrSPEIts/';
Path_HazardSSP = '../output/19_HazardSSP/';

system(['rm -rf ',Path_HazardSSP]);
system(['mkdir -p ',Path_HazardSSP]);

RefeName = [Path_LandCover,'LCTIGBP_USGS_MCD12Q1_Y10_CMG050DEG_20012010.tif'];  %Landcover坐标
[LandCover,R]= readgeoraster(RefeName);
Proj = geotiffinfo(RefeName);


% -------- 模型 & 情景 --------
ModeList = {'CMCC-ESM2','CNRM-ESM2-1','IPSL-CM6A-LR','MPI-ESM1-2-HR'};
SSPList  = {'ssp126','ssp245','ssp370','ssp585'};

% -------- 20 年段 --------
Periods = [
    1980 2000;
    2001 2020;
    2021 2040;
    2041 2060;
    2061 2080;
    2081 2100];

% -------- 干旱等级 --------
LevelList  = {[-1.5, -1], [-2, -1.5], [-inf, -2]};  % Moderate/Severe/Extreme
LevelNames = {'Moderate','Severe','Extreme'};

for m = 1:numel(ModeList)
    ModeName = ModeList{m};
   
    for s = 1:numel(SSPList)
        SSPName = SSPList{s};
       

        % 创建输出情景文件夹
        OutDir = [Path_HazardSSP, ModeName, '/',SSPName, '/'];
        system(['mkdir -p ', OutDir]);

        % ============ 循环 6 个 20 年 period ===============
        for p = 1:size(Periods,1)

            yr1 = Periods(p,1);
            yr2 = Periods(p,2);

            % ---- 读取 20 年 SPEI 切片 ----
            InFile = [Path_SPEIts, ModeName, '/', ...
                      ModeName,'_',SSPName,'_',num2str(yr1),'_',num2str(yr2),'_YrSPEI.mat'];

            load(InFile, 'SPEI20yr');   % (Row × Col × Years)

            [nRow, nCol, nYear] = size(SPEI20yr);
            Num = nRow * nCol;

            % 重塑为 (年 × 像元) 方便统计
            SPEIts = reshape(SPEI20yr, Num, nYear)';
            
            % =========== 计算三个干旱等级的 Hazard ===========
            for lv = 1:numel(LevelList)

                Range = LevelList{lv};
                LvName = LevelNames{lv};

                % === 概率 P ===
                validCnt   = sum(isfinite(SPEIts),1);
                droughtCnt = sum(SPEIts <= Range(2) & SPEIts > Range(1), 1);
                P = droughtCnt ./ validCnt;
                P(validCnt==0) = NaN;

                % === 平均强度 I ===
                I = nan(1,Num);
                for px = 1:Num
                    pix = SPEIts(:,px);
                    if all(isnan(pix)), continue; end
                    
                    droughtVals = pix(pix <= Range(2) & pix > Range(1));
                    if isempty(droughtVals), continue; end
                    
                    I(px) = mean(droughtVals,'omitnan');
                end

                % === Hazard ===
                H = P .* abs(I);

                % === 还原空间 ===
                Hmap = reshape(H, nRow, nCol);
                Pmap = reshape(P, nRow, nCol);
                Imap = reshape(I, nRow, nCol);

                % === 保存 ===
                OutFile = [OutDir, 'Hazard_',LvName,'_',num2str(yr1),'_',num2str(yr2),'.mat'];

                save(OutFile, 'Hmap','-v7.3');
                disp(['Saved → ', OutFile]);
            end
        end
    end
end

disp('=== ALL DONE ===');
