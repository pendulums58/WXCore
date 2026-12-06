-- WX24-P4-020 熾型心　緑姫
-- 【常】：このルリグはあなたのルリグトラッシュにあるレベル３の＜緑子＞と同じカード名としても扱い、そのルリグの【自】能力を得る。
-- 【出】エクシード４：あなたのエナゾーンからシグニを１枚まで対象とし、それを場に出す。その後、あなたのシグニ１体を対象とし、ターン終了時まで、それは【Ｓランサー】を得る。
-- 【起】《ゲーム１回》ワナ《緑×0》：《リコレクトアイコン》［４枚以上］次の対戦相手のターン終了時まで、あなたのすべてのシグニのパワーを＋5000し、それらは【シャドウ（パワーがこのシグニのパワーの半分以下のシグニ）】を得る。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  -- [の間] 【常】 루리그 트래시에 있는 레벨 3 ＜緑子＞의 이름으로도 취급하고, 그 【自】 능력을 얻는다(FAQ 1)
  local function lv3(e,l) return l:IsType(TYPE_LRIG) and l:GetLevel()==3 and l:IsLrigType(LRIG_MIDORIKO) end
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_SINGLE)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_ADD_NAME)
  e0:SetRange(LOCATION_LRIG)
  e0:SetTarget(lv3)
  c:RegisterEffect(e0)
  local g0=Effect.CreateEffect(c)
  g0:SetType(EFFECT_TYPE_SINGLE)
  g0:SetDescription(aux.Ability(id,0))
  g0:SetCode(EFFECT_GAIN_ABILITIES)
  g0:SetRange(LOCATION_LRIG)
  g0:SetTargetRange(LOCATION_LTRASH,0)
  g0:SetValue(ABILITY_AUTO)
  g0:SetTarget(lv3)
  c:RegisterEffect(g0)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetExceedCost(4)
  e1:SetOperation(function(e,tp)
    local x=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if x then Duel.PutOnField(x,tp) end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SIGNI,0,1,1,nil):GetFirst()
    if tc then aux.GrantKeyword(e,tc,EFFECT_S_LANCER) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    if not recollect(tp,4) then return end
    for tc in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do
      -- [まで] 次の対戦相手のターン終了時まで
      local e1=aux.AddPower(e,tc,5000)
      e1:SetReset(RESET_PHASE+PHASE_END,2)
      local e3=Effect.CreateEffect(e:GetHandler())
      e3:SetType(EFFECT_TYPE_SINGLE)
      e3:SetCode(EFFECT_SHADOW)
      e3:SetValue(function(e4,x) return x:IsSigni() and x:GetPower()*2<=e4:GetHandler():GetPower() end)
      e3:SetReset(RESET_PHASE+PHASE_END,2)
      tc:GrantEffect(e3)
    end
  end)
  c:RegisterEffect(e2)
end
