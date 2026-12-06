-- WX24-P4-017 ロストコード・ピルルク　X
-- 【常】：このルリグはあなたのルリグトラッシュにあるレベル３の＜ピルルク＞と同じカード名としても扱い、そのルリグの【自】能力を得る。
-- 【出】エクシード４：あなたのトラッシュからスペルと青のシグニをそれぞれ１枚まで対象とし、それらを手札に加える。
-- 【起】《ゲーム１回》アプリ《青×0》：《リコレクトアイコン》［４枚以上］このターン、あなたがカードを１枚引くか、対戦相手が手札を１枚捨てたとき、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－4000する。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  -- [の間] 【常】 루리그 트래시에 있는 레벨 3 ＜ピルルク＞의 이름으로도 취급하고, 그 【自】 능력을 얻는다(FAQ 1)
  local function lv3(e,l) return l:IsType(TYPE_LRIG) and l:GetLevel()==3 and l:IsLrigType(LRIG_PIRULUK) end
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
    local a=Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_SPELL) end,tp,LOCATION_TRASH,0,0,1,nil)
    local b=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_BLUE) end,tp,LOCATION_TRASH,0,0,1,nil)
    a:Merge(b)
    if a:GetCount()>0 then Duel.SendToHand(a) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  -- 1장마다 발동(FAQ 2)
  e2:SetOperation(function(e,tp)
    if not recollect(tp,4) then return end
    local h=e:GetHandler()
    local function minus(e2,tp2)
      local tc=Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SIGNI,1,1,nil):GetFirst()
      if tc then aux.AddPower(e,tc,-4000) end
    end
    -- [の間] 「このターン」
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,2))
    e1:SetCode(EVENT_DRAW_ONE)
    e1:SetCondition(function(e2,tp2,eg,ep) return ep==tp2 end)
    e1:SetOperation(minus)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
    local e3=Effect.CreateEffect(h)
    e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e3:SetDescription(aux.Ability(id,2))
    e3:SetCode(EVENT_TO_TRASH)
    e3:SetCondition(function(e2,tp2,eg,ep,ev,re,r)
      return r&REASON_DISCARD~=0 and eg:Filter(function(x) return x:GetOwner()~=tp2 end,nil):GetCount()>0
    end)
    e3:SetOperation(function(e2,tp2,eg)
      for _=1,eg:Filter(function(x) return x:GetOwner()~=tp2 end,nil):GetCount() do minus(e2,tp2) end
    end)
    e3:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e3,tp)
  end)
  c:RegisterEffect(e2)
end
