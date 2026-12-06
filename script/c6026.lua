-- WXDi-P16-088 混天　A・アロー
-- 【チーム】＜夢限少女＞（あなたの場に＜夢限少女＞のルリグ３体がいるなら【チーム自】が有効になる）
-- 【チーム自】《ターン１回》：あなたのルリグ１体がアタックしたとき、対戦相手が《無》を支払うか手札を１枚捨てるか自分のシグニ１体を場からトラッシュに置かないかぎり、対戦相手のライフクロス１枚をクラッシュする。
-- 【常】：あなたの場に＜夢限少女＞のルリグが３体いないかぎり、このカードはすべての領域で色を失う。
local s,id=GetID()
function s.initial_effect(c)
  -- 상대가 셋 중 하나를 하거나 하지 않는다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return Duel.IsTeam(tp,"夢限少女") and x~=nil and x:GetControler()==tp and x:IsLocation(LOCATION_LRIG+LOCATION_ASSIST)
  end)
  e1:SetOperation(function(e,tp)
    local o=1-tp
    local opts,acts={},{}
    if Duel.CanPayEna(o,"{C}") then opts[#opts+1]=aux.STR.PAY_C acts[#acts+1]=function() return Duel.PayEna(o,"{C}") end end
    if Duel.GetMatchingGroup(nil,o,LOCATION_HAND,0,nil):GetCount()>0 then opts[#opts+1]=aux.STR.DISCARD1 acts[#acts+1]=function() return aux.Discard(o,1)>0 end end
    local sg=Duel.GetMatchingGroup(Card.IsSigni,o,LOCATION_SIGNI,0,nil)
    if sg:GetCount()>0 then opts[#opts+1]=aux.Stringid(id,0) acts[#acts+1]=function() return Duel.SendToTrash(Duel.SelectCards(o,sg,1,1),REASON_EFFECT)>0 end end
    opts[#opts+1]=aux.Stringid(id,1)
    local m=Duel.SelectOption(o,table.unpack(opts))+1
    if acts[m] and acts[m]() then return end
    Duel.Crush(o,1)
  end)
  c:RegisterEffect(e1)
  -- [の間] 【常】 모든 영역에서(덱·패·트래시·에나에서도)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EFFECT_CHANGE_COLOR)
  e2:SetRange(LOCATION_SZONE+aux.LOCATION_NONFIELD)
  e2:SetCondition(function(e) return not Duel.IsTeam(e:GetHandlerPlayer(),"夢限少女") end)
  e2:SetValue(0)
  c:RegisterEffect(e2)
end
