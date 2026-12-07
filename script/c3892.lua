-- WX25-P1-034 創造の針姫　ヤミノ＝Ⅲ
-- 【自】《相手ターン》《ターン１回》：あなたの＜怪異＞のシグニ１体が場を離れたとき、クラフトの《幻怪　ヤミノザンシ》１つを場に出す。
-- 【起】《ゲーム１回》ビギニング《黒×0》：ヤミノアーツのクラフトから２種類を１枚ずつ公開しルリグデッキに加える。（ヤミノアーツは５種類ある）
local s,id=GetID()
local ARTS={3970,3971,3972,3973,3974}  -- ダーク・バウンダリー, 背闇之陣, ダーク・アナライズ, 闇気揚々, ダーク・アウト
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_LEAVE_FIELD)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    return Duel.GetTurnPlayer()~=tp and eg:Filter(function(x) return x:GetPreviousControler()==tp and x:IsType(TYPE_SIGNI) and x:IsClass(0,RACE_KAII) end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    local x=Duel.AddCraft(3975,tp)
    if x then Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e1)
  -- 같은 종류 2장은 안 된다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local left={1,2,3,4,5}
    for _=1,2 do
      local opts={}
      for _,k in ipairs(left) do opts[#opts+1]=aux.Stringid(id,k-1) end
      local i=Duel.SelectOption(tp,table.unpack(opts))+1
      local x=Duel.AddCraft(ARTS[left[i]],tp)
      if x then Duel.RevealCards(Group.CreateGroup(x)) end
      table.remove(left,i)
    end
  end)
  c:RegisterEffect(e2)
end
