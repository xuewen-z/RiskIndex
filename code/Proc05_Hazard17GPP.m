clear;clc;

addpath(genpath('./'));

%% === 年度 Hazard 计算（逐时标、逐年份、逐像元） ===
Path_SPEIts = '../output/04_MulSPEIts/';
Path_Hazard = '../output/05_Hazard17GPP/';

system(['rm -rf ',Path_Hazard]);
system(['mkdir -p ',Path_Hazard]);

% SPEIList = {'spei03','spei06','spei12'};
SPEIList = {'spei12'};

% === 干旱等级阈值 ===
LevelList = {[-1.5, -1], [-2, -1.5], [-inf, -2]};  % 三个等级区间
LevelNames = {'Moderate','Severe','Extreme'};          % 输出文件标签

for i = 1:numel(SPEIList)
    SPEIName = SPEIList{i};
    
   % === 一次性读入 2001-2022 的 SPEI 数据 ===
        S = load([Path_SPEIts,SPEIName,'.MulYrSPEI.mat']);  
        SPEIyr = S.MulYrSPEI;   % 保证变量名一致

        [nRow,nCol,nYear] = size(SPEIyr);
        Num = nRow*nCol;
        SPEIts = reshape(SPEIyr, Num, nYear)';   % 22×N

       for lv = 1:numel(LevelList)
        Range = LevelList{lv};
        LvName = LevelNames{lv};

        % === 概率 P ===
        validCnt   = sum(isfinite(SPEIts),1);          % 每像元有效年数
        droughtCnt = sum(SPEIts <= Range(2) & SPEIts > Range(1), 1);              % 干旱年数
        P = droughtCnt ./ validCnt;                    % 概率
        P(validCnt==0) = NaN;
        
        % === 强度 I ===
        I = nan(1,Num);
        for p = 1:Num
            speiPix = SPEIts(:,p);
                if all(isnan(speiPix)), continue; end
            droughtVals = speiPix(speiPix <= Range(2) & speiPix > Range(1));
            if isempty(droughtVals), continue; end
            I(p) = mean(droughtVals,'omitnan');   % 平均 SPEI，负值
        end
        
        % === Hazard H = P * I ===
        H = P .* abs(I);   % 取绝对值后为正数（越大代表越危险）
        
        % === 还原空间 ===
        Hmap = reshape(H, nRow, nCol);
        Pmap = reshape(P, nRow, nCol);
        Imap = reshape(I, nRow, nCol);
        
        % === 保存 ===
        save([Path_Hazard,SPEIName, '.Hazard_', LvName, '.mat'], ...
             'Hmap','Pmap','Imap','-v7.3');
        
        disp(['Hazard done: ', SPEIName])
    end
end
    

