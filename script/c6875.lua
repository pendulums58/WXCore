-- WXK09-001 糾う者
-- 【常】：このルリグにグロウするためのルリグタイプは無視される。
-- 【自】：あなたのメインフェイズ開始時、センタールリグの下から対象のカード１枚をルリグトラッシュに置くか、シグニゾーンかエナゾーンから対象のカード１枚をトラッシュに置くか、ライフクロス１枚をトラッシュに置く。
-- 【出】：無色ではないシグニのカード名１つを宣言する。このゲームの間、あなたのメインデッキと手札と場にある宣言したシグニの基本レベルは０になり、あなたは宣言したシグニを限定条件を無視して場に出せる。
local s,id=GetID()
function s.initial_effect(c)
  -- 그로우 코스트 「《白/赤/青/緑/黒》×５ or キー」: 에나 대신 내 키 1장을 장에서 루리그 트래시에 둘 수 있다
  local key=nil  -- 선언 때 고른 키. 확정되면 루리그 트래시에
  local p0=Effect.CreateEffect(c)
  p0:SetType(EFFECT_TYPE_SINGLE)
  p0:SetCode(EFFECT_GROW_PROC)
  p0:SetMinCost(function(e,tp,base)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_KEY,0,nil):GetCount()>0 then return "" end
    return base
  end)
  p0:SetDeclare(function(e,tp)
    key=nil
    local keys=Duel.GetMatchingGroup(nil,tp,LOCATION_KEY,0,nil)
    if keys:GetCount()>0 and (not Duel.CanPayEna(tp,Duel.GetUseCost()) or Duel.SelectYesNo(tp)) then
      key=Duel.SelectCards(tp,keys,1,1):GetFirst()
      Duel.SetUseCost("")
    end
  end)
  p0:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if key then Duel.SendToLrigTrash(key,REASON_COST) end
  end)
  c:RegisterEffect(p0)
  -- [の間] 【常】 이 루리그에 그로우할 때 루리그 타입은 무시(이 루리그에서 다른 루리그로는 아니다, WX14-003 FAQ 1)
  local g0=Effect.CreateEffect(c)
  g0:SetType(EFFECT_TYPE_SINGLE)
  g0:SetDescription(aux.Ability(id,0))
  g0:SetCode(EFFECT_GROW_ANY_TYPE)
  g0:SetRange(LOCATION_LDECK)
  c:RegisterEffect(g0)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_PHASE_START+PHASE_MAIN)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp,eg)
    local lc=e:GetHandler()
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))
    if m==0 then
      local g=lc:GetUnderGroup()
      if g:GetCount()>0 then Duel.SendToLrigTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT) end
    elseif m==1 then
      local x=Duel.SelectTarget(tp,nil,tp,LOCATION_SZONE+LOCATION_ENA,0,1,1,nil):GetFirst()
      if x then Duel.SendToTrash(x,REASON_EFFECT) end
    else
      local l=Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil)
      if l:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp,l,1,1),REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  -- [の間] このゲームの間: 선언한 시그니의 기본 레벨 0, 한정 조건을 무시하고 낼 수 있다
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp,eg)
    local cid=Duel.AnnounceCard(tp)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CHANGE_LEVEL)
    e1:SetTargetRange(LOCATION_MDECK+LOCATION_HAND+LOCATION_SZONE,0)
    e1:SetTarget(function(e,x) return x:IsSigni() and x:IsCardName(cid) end)
    e1:SetValue(0)
    Duel.RegisterEffect(e1,tp)
    local e2=Effect.CreateEffect(e:GetHandler())
    e2:SetType(EFFECT_TYPE_FIELD)
    e2:SetCode(EFFECT_IGNORE_LIMIT_CARD)
    e2:SetTargetRange(1,0)
    e2:SetTarget(function(e3,x) return x:IsSigni() and x:IsCardName(cid) end)
    Duel.RegisterEffect(e2,tp)
  end)
  c:RegisterEffect(e2)
end
