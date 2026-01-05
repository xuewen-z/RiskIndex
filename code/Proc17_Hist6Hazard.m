clear; clc;
addpath(genpath('./'));

%% === 路径 ===
Path_SPEIts = '../output/16_CMIP6SPEI_05DEG/';   % 存放每个模型的SPEI数据
Path_Hazard = '../output/17_Hist6Hazard/';

system(['rm -rf ',Path_Hazard]);
system(['mkdir -p ',Path_Hazard]);

%% === 参数设置 ===
tauList   = [-1];   % 阈值，可改为 [0 -1 -1.5 -2]
SPEIList  = {'SPEI_3','SPEI_6','SPEI_12'};   % 三个时标
ModelList = {'CMCC-ESM2','IPSL-CM6A-LR','MPI-ESM1-2-HR'}; % ,'CNRM-ESM2-1' 四个模式（根据实际文件夹修改）
SSPList  = {'historical'};


%% === 循环计算 ===
for m = 1:3
    ModelName = ModelList{m};
    % 
    % OutDir = fullfile(Path_Hazard, ModelName);
    % system(['mkdir -p ', OutDir]);
    
    for i = 1:numel(SPEIList)
        SPEIName = SPEIList{i};
        
         for s = 1:numel(SSPList)
             SSPName = SSPList{s};
       
        InFile = fullfile(Path_SPEIts,ModelName,[ModelName,'_',SPEIName,'_',SSPName,'.MulYrSPEI_050DEG.tif']);
        FileList = dir(InFile);
         % === 读取 GeoTIFF ===
            [SPEIyr, R] = readgeoraster(InFile); % (nRow × nCol × nYear)
             
            % === 后续 Hazard 计算 ===
            [nRow,nCol,nYear] = size(SPEIyr);
            Num = nRow*nCol;
            SPEIts = reshape(SPEIyr, Num, nYear)';   % (nYear × Num)
           

            for tt = 1:numel(tauList)
                tau = tauList(tt);
                
                % 概率
                validCnt   = sum(isfinite(SPEIts),1);
                droughtCnt = sum(SPEIts < tau,1);
                P = droughtCnt ./ validCnt;
                P(validCnt==0) = NaN;
                
                % 强度
                I = nan(1,Num);
                for p = 1:Num
                    speiPix = SPEIts(:,p);
                    if all(isnan(speiPix)), continue; end
                    droughtVals = speiPix(speiPix < tau);
                    if isempty(droughtVals), continue; end
                    I(p) = mean(droughtVals,'omitnan');
                end
                
                % Hazard
                H = P .* abs(I);
                
                % 还原空间
                Hmap = reshape(H, nRow, nCol);
                Pmap = reshape(P, nRow, nCol);
                Imap = reshape(I, nRow, nCol);
                
                % === 保存结果 ===
                OutFile = fullfile(Path_Hazard, ...
                    sprintf('%s_%s_%s.Hazard_tau%s12.mat', ...
                            ModelName, SPEIName, SSPName, ...
                            strrep(num2str(tau),'-.','m')));
                save(OutFile, 'Hmap','Pmap','Imap','-v7.3');
                
                disp(['Hazard done: ', ModelName,' - ', SPEIName,' - ',SSPName]);
            end
        end
    end
end