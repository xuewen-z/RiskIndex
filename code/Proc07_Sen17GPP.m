
clear;clc;

addpath(genpath('./'));

Path_LandCover = '../input/';
Path_AnuGPP = '../output/02_Mul17AnuGPP/';
Path_SPEIts = '../output/04_MulSPEIts/';
Path_GPPSen = '../output/07_Sen17GPP/';

system(['rm -rf ',Path_GPPSen]);
system(['mkdir -p ',Path_GPPSen]);

RefeName = [Path_LandCover,'LCTIGBP_USGS_MCD12Q1_Y10_CMG050DEG_20012010.tif'];  %Landcover坐标
[LandCover,R]= readgeoraster(RefeName);
Proj = geotiffinfo(RefeName);

% === 读取逐年 GPP 数据 ===
load([Path_AnuGPP,'AnuGPP.A2001A2022.mat']);  
[nRow,nCol,nYear] = size(MulYrGPP);
Num = nRow*nCol;


% === reshape GPP 为 (Year × Pixel) ===
GPPts = reshape(MulYrGPP, Num, nYear)';   % 22×N

% SPEIList = {'spei03','spei06','spei12'};
SPEIList = {'spei12'};


% === 干旱等级阈值 ===
LevelList = {[-1.5, -1], [-2, -1.5], [-inf, -2]};  % 三个等级区间
LevelNames = {'Moderate','Severe','Extreme'};          % 输出文件标签


%% 主循环：逐个 SPEI 时标计算并保存
for s = 1:numel(SPEIList)
    SPEIName = SPEIList{s};

    % 读取 SPEI
    Tmp = load([Path_SPEIts, SPEIName,'.MulYrSPEI.mat']);  
    SPEIts = reshape(Tmp.MulYrSPEI, Num, nYear)';   % 22×N

    for lv = 1:numel(LevelList)
        Range = LevelList{lv};
        LvName = LevelNames{lv};

        % 初始化输出
        SenAvgGPP   = nan(1, Num);        % 干旱年敏感性均值
        SenYrGPP    = nan(Num, nYear);    % 每年的敏感性
        EventCount  = nan(1, Num);        % 干旱年数

    % 主循环（逐像元）
    for i = 1 :Num %70440
        y = GPPts(:, i);  % GPP 时间序列 
        x = SPEIts(:, i); % SPEI 时间序列

         if all(isnan(y)) || all(isnan(x)) || std(y) == 0
                        continue;
                    end

        % === 基线：固定为 -1 ≤ SPEI ≤ 1 的平均 GPP（正常气候条件） ===
        BaseMask = (x >= -1) & (x <= 1) & ~isnan(y);
        if sum(BaseMask) == 0
            continue;
        end
        GPPbase = mean(y(BaseMask),'omitnan');

        % === 当前干旱等级下的年份 逐年计算 ===
        DroughtMask = (x <= Range(2) & x > Range(1)) & ~isnan(y);
        ndrought = sum(DroughtMask);
        if ndrought == 0
            continue;
        end

        % === 计算敏感性 ===
        Slist = nan(ndrought,1);
        count = 0;
        for yr = 1:nYear
            if DroughtMask(yr)
                GPPdrought = y(yr);
                DeltaGPP = abs(GPPdrought - GPPbase) / GPPbase;
                I = x(yr);   % 当年 SPEI
                if isnan(I) || I == 0
                    continue;
                end
                count = count + 1;
                Slist(count) = DeltaGPP / abs(I);
                SenYrGPP(i,yr) = Slist(count);   % 存逐年结果
            end
        end

        if count > 0
            SenAvgGPP(i)   = mean(Slist(1:count),'omitnan'); % 所有干旱年的 St 平均
            EventCount(i)  = count;
        end
    end

    % === 还原成空间矩阵 ===
    SenMap = reshape(SenAvgGPP, nRow, nCol);
    SenMap(LandCover>=11 & LandCover<=17) = nan; % 剔除非自然植被

    % === 保存该时标结果 ===
    save([Path_GPPSen,'Sen_',SPEIName, LvName,'.mat'], ...
         'SenMap','EventCount','-v7.3');

    disp(['Done: ',SPEIName])
    end
end


