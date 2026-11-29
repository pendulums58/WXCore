-- WX14-032 サーバント　∞
-- 【常】：【マルチエナ】
-- 【出】：メインデッキ、手札、シグニゾーン、トラッシュのいずれか１つを指定する。
-- 【常】：このシグニの【出】能力で指定された領域にある対戦相手のシグニであるカードはクラスと色を失い、＜精元＞を得る。
-- ライフバースト：あなたのトラッシュから《ガードアイコン》を持つシグニを２枚まで対象とし、それらを手札に加える。
local s,id=GetID()
s.area=setmetatable({},{__mode="k"})  -- [이 카드] = 【出】으로 지정한 영역
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_MULTI_ENA)
  e1:SetRange(LOCATION_ENA)
  c:RegisterEffect(e1)
  -- 【出】 영역 하나를 지정한다(이 카드에 기억. 장을 떠나면 새 객체라 지워진다)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,1))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetOperation(function(e,tp)
    local locs={LOCATION_MDECK,LOCATION_HAND,LOCATION_SZONE,LOCATION_TRASH}
    s.area[e:GetHandler()]=locs[Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2),aux.Stringid(id,3))+1]
  end)
  c:RegisterEffect(e3)
  -- [の間] 【常】 지정한 영역의 상대 시그니 카드는 클래스와 색을 잃고 ＜精元＞를 얻는다
  local function area(e) return s.area[e:GetHandler()] end
  for _,v in ipairs({{EFFECT_SET_CLASS,aux.Class(SYS_SEIGEN,0)},{EFFECT_CHANGE_COLOR,0}}) do
    local e4=Effect.CreateEffect(c)
    e4:SetType(EFFECT_TYPE_FIELD)
    e4:SetDescription(aux.Ability(id,2))
    e4:SetCode(v[1])
    e4:SetRange(LOCATION_SZONE)
    e4:SetTargetRange(0,LOCATION_MDECK+LOCATION_HAND+LOCATION_SZONE+LOCATION_TRASH)
    e4:SetTarget(function(e,x) local a=area(e) return a~=nil and x:IsSigni() and x:IsLocation(a) end)
    e4:SetValue(v[2])
    c:RegisterEffect(e4)
  end
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasGuardIcon() end,tp,LOCATION_TRASH,0,0,2,nil)
  end)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g) end
  end)
  c:RegisterEffect(e2)
end
