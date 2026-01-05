function Cmap=yellow2red2(WithNaN)

 
mycolorpoint=[255, 243, 186;
            255, 222, 163;
            255, 191, 142;
            255, 158, 121;
            247, 119, 101;
            231,  79, 79;
            200,  36, 45;
            153,  14, 29];
mycolorposition=[1 8 15 22 29 36 43 50];
mycolormap_r=interp1(mycolorposition,mycolorpoint(:,1),1:50,'linear','extrap');
mycolormap_g=interp1(mycolorposition,mycolorpoint(:,2),1:50,'linear','extrap');
mycolormap_b=interp1(mycolorposition,mycolorpoint(:,3),1:50,'linear','extrap');

colormap=[mycolormap_r',mycolormap_g',mycolormap_b']./255;
colormap=round(colormap*10^4)/10^4;

% Yellow2Red=flipud(colormap);
    
  Cmap=colormap;

    if nargin<1
      WithNaN=0;
    end
    
    if WithNaN ~= 0
        Cmap=[1,1,1;Cmap];
    end
    
end