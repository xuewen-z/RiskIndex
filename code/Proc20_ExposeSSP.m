clear; clc;
addpath(genpath('./'));


Path_SPEI20 = '../output/17_CMIP20yrSPEIts/';      % 20年 SPEI
Path_GPPts = '../output/18_CMIP20yrGPPts/';         % 20年 GPP
Path_Expose = '../output/20_ExposeSSP/';

system(['rm -rf ',Path_Expose]);
system(['mkdir -p ',Path_Expose]);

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

% ===== 非干旱阈值 =====
tauLow  = -1;   % 正常气候下限
tauHigh =  1;   % 正常气候上限

for m = 1:numel(ModeList)

    ModeName = ModeList{m};
  
    for s = 1:numel(SSPList)

        SSPName = SSPList{s};
       
        % 输出目录
        OutDir = [Path_Expose, ModeName, '/', SSPName, '/'];
        system(['mkdir -p ',OutDir]);

        % ===== 遍历 6 个 20 年段 =====
        for p = 1:size(Periods,1)

            yr1 = Periods(p,1);
            yr2 = Periods(p,2);

            % === 载入 SPEI20 ===
            SPEI_File = [Path_SPEI20, ModeName, '/', ...
                ModeName,'_',SSPName,'_',num2str(yr1),'_',num2str(yr2),'_YrSPEI.mat'];

            load(SPEI_File,'SPEI20yr');

            % === 载入 GPP20 ===
            GPP_File = [Path_GPPts, ModeName, '/', ...
                ModeName,'_',SSPName,'_',num2str(yr1),'_',num2str(yr2),'_YrGPP.mat'];

            load(GPP_File,'GPP20yr');

            [nRow,nCol,nYear] = size(SPEI20yr);

            ExposeMap = nan(nRow,nCol);

            % ========== 逐像元计算暴露（非干旱年份 GPP 平均）==========
            for r = 1:nRow
                for c = 1:nCol

                    spei_ts = squeeze(SPEI20yr(r,c,:));
                    gpp_ts  = squeeze(GPP20yr(r,c,:));

                    if all(isnan(spei_ts)) || all(isnan(gpp_ts))
                        continue;
                    end

                    % 非干旱年份
                    Mask = (spei_ts >= tauLow) & (spei_ts <= tauHigh) & ~isnan(gpp_ts);

                    if sum(Mask)==0
                        continue;
                    end

                    ExposeMap(r,c) = mean(gpp_ts(Mask),'omitnan');

                end
            end

            % ==== 保存结果 ====
            OutFile = [OutDir,'Expose_',num2str(yr1),'_',num2str(yr2),'.mat'];
            save(OutFile,'ExposeMap','-v7.3');

            disp(['Saved → ',OutFile]);

        end
    end
end

disp('=== ALL DONE (Exposure) ===');
