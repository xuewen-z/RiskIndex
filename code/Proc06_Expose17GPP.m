clear;clc;

addpath(genpath('./'));

%% === 年度 Expose 计算（逐时标、逐年份、逐像元） ===
Path_AnuGPP = '../output/02_Mul17AnuGPP/';
Path_SPEIts = '../output/04_MulSPEIts/';
Path_Expose = '../output/06_Expose17GPP/';

system(['rm -rf ',Path_Expose]);
system(['mkdir -p ',Path_Expose]);


% === 读取逐年 GPP 数据 ===
load([Path_AnuGPP,'AnuGPP.A2001A2022.mat']);  
[nRow,nCol,nYear] = size(MulYrGPP);

tauLow  = -1;   % 非干旱下限
tauHigh =  1;   % 非干旱上限
% SPEIList = {'spei03','spei06','spei12'};
SPEIList = {'spei12'};

for i = 1:numel(SPEIList)
    SPEIName = SPEIList{i};
    
   % === 一次性读入 2001-2022 的 SPEI 数据 ===
        S = load([Path_SPEIts,SPEIName,'.MulYrSPEI.mat']);  
        SPEIyr = S.MulYrSPEI;    % 300×720×22

     
           ExposeMap = nan(nRow,nCol);  % 输出矩阵
        
        for r = 1:nRow  % 152
            for c = 1:nCol  %332
                SPEIts = squeeze(SPEIyr(r,c,:));   % 22×1
                GPPts  = squeeze(MulYrGPP(r,c,:));    % 22×1
                
                if all(isnan(SPEIts)) || all(isnan(GPPts))
                    continue;
                end
                
                % === 筛选非干旱年份 ===
                % NormalMask = SPEIts >= tau & ~isnan(GPPts);
                NormalMask = (SPEIts >= tauLow) & (SPEIts <= tauHigh) & ~isnan(GPPts);

                
                if sum(NormalMask) == 0
                    continue;   % 无非干旱年份，暴露为 NaN
                end
                
                % === 暴露 = 非干旱年份的平均 GPP ===
                ExposeMap(r,c) = mean(GPPts(NormalMask),'omitnan');
            end
        end

            % 保存 .mat（建议）：H 为 300x720 的年度概率
            save([Path_Expose,'Expose.',SPEIName, '.NoneDrought', '.mat'],'-regexp','^ExposeMap*');
      
   
    disp(['Well done: ', SPEIName])
    
end
