clear;clc;
addpath(genpath('./'));

%% ===== 动态适应能力 (C) 计算 =====

Path_LandCover = '../input/';
Path_SPEI20    = '../output/17_CMIP20yrSPEIts/';      % 20年 SPEI
Path_GPP20     = '../output/18_CMIP20yrGPPts/';       % 20年 GPP
Path_Capacity  = '../output/22_CapaSSP/';

system(['rm -rf ',Path_Capacity]);
system(['mkdir -p ',Path_Capacity]);

%% ===== 读取 LandCover =====
LCfile = [Path_LandCover, ...
    'LCTIGBP_USGS_MCD12Q1_Y10_CMG050DEG_20012010.tif'];

[LandCover,R] = readgeoraster(LCfile);
LandCover = double(LandCover);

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
LevelList  = {[-1.5, -1], [-2, -1.5], [-inf, -2]};
LevelNames = {'Moderate','Severe','Extreme'};


%%                   主  循  环（模型 × 情景）

for m = 1:numel(ModeList)
    ModeName = ModeList{m};
  
    for s = 1:numel(SSPList)
        SSPName = SSPList{s};

        % 创建输出文件夹
        OutDir = [Path_Capacity, ModeName, '/', SSPName, '/'];
        system(['mkdir -p ', OutDir]);

        %% ===== 遍历 6 个时间段（20 年） =====
        for p = 1:size(Periods,1)

            yr1 = Periods(p,1);
            yr2 = Periods(p,2);

            % ===== 读取 SPEI =====
            SPEI_File = [Path_SPEI20, ModeName, '/', ...
                ModeName,'_',SSPName,'_',num2str(yr1),'_',num2str(yr2),...
                '_YrSPEI.mat'];

            load(SPEI_File,'SPEI20yr');

            % ===== 读取 GPP =====
            GPP_File = [Path_GPP20, ModeName, '/', ...
                ModeName,'_',SSPName,'_',num2str(yr1),'_',num2str(yr2),...
                '_YrGPP.mat'];

            load(GPP_File,'GPP20yr');

            [nRow,nCol,nYear] = size(SPEI20yr);
            Num = nRow * nCol;

            % 重塑成 (年 × 像元)
            SPEIts = reshape(SPEI20yr, Num, nYear)';
            GPPts  = reshape(GPP20yr, Num, nYear)';


            %% ===== 针对三个干旱等级分别计算 =====
            for lv = 1:numel(LevelList)

                Range  = LevelList{lv};
                LvName = LevelNames{lv};

                Cavg      = nan(1,Num);
                EventCnt  = nan(1,Num);
                Cyr       = nan(Num,nYear);

                %% ===== 逐像元计算 =====
                for px = 1:Num

                    x = SPEIts(:,px);   % SPEI 序列
                    y = GPPts(:,px);    % GPP 序列

                    if all(isnan(x)) || all(isnan(y))
                        continue;
                    end

                  % ===== 计算基线（正常气候期 -1 ≤ SPEI ≤ 1）=====
                    BaseMask = (x >= -1) & (x <= 1) & ~isnan(y);
                    if sum(BaseMask) == 0
                        continue;
                    end

                    GPPbase = mean(y(BaseMask),'omitnan');

                    % -- 当前等级的干旱年份 --
                    Dmask = (x <= Range(2) & x > Range(1)) & ~isnan(y);
                    if sum(Dmask)==0
                        continue;
                    end

                    droughtYrs = find(Dmask);
                    Clist = nan(numel(droughtYrs),1);
                    count = 0;

                    % ===== 逐年计算 C =====
                    for k = 1:numel(droughtYrs)

                        yr = droughtYrs(k);

                        % 下一年必须有值才能计算恢复 Δ
                        if yr == nYear || isnan(y(yr+1))
                            continue;
                        end

                        Ye  = y(yr);      % 干旱年 GPP
                        Ye1 = y(yr+1);    % 干旱后一年 GPP


                        % --- 抵抗力 Ω ---
                                              
                        if Ye > GPPbase
                        Omega = Inf;
                        else
                        Omega = GPPbase / abs(Ye - GPPbase);
                        
                        end

                        % if Omega < 1
                        % Omega = 1;
                        % end

                        % --- 恢复 Δ ---
                        if Ye1 > GPPbase
                        delta = Inf;
                        else
                        delta = abs(Ye - GPPbase) / abs(Ye1 - GPPbase);
                        end

                       
                        if  delta < 1
                            delta = 1;
                        end

                        % --- 适应力 C ---
                        Cs = 1 - 1/Omega;
                        Cl = 1 - 1/delta;

                        Ct = Cs * Cl;

                        if isfinite(Ct)
                            count = count + 1;
                            Clist(count) = Ct;
                            Cyr(px,yr)  = Ct;
                        end
                    end

                    if count > 0
                        Cavg(px)     = mean(Clist(1:count),'omitnan');
                        EventCnt(px) = count;
                    end
                end

                % ===== 还原成空间 =====
                CapaMap = reshape(Cavg, nRow, nCol);
                CapaMap(LandCover>=11 & LandCover<=17) = nan;

                % ===== 保存 =====
                OutFile = [OutDir,'Capa_',LvName,'_',num2str(yr1),...
                           '_',num2str(yr2),'.mat'];

                save(OutFile,'CapaMap','-v7.3');

                disp(['Saved → ',OutFile]);

            end
        end
    end
end

disp('=== ALL DONE (Capacity SSP) ===');
